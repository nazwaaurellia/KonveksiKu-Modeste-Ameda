<?php

namespace App\Http\Controllers;

use App\Models\Order;
use App\Models\Payment;
use App\Services\PriceCalculator;
use App\Support\Notify;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OrderController extends Controller
{
    private const RELATIONS = ['items', 'files', 'payments'];

    /** GET /api/orders : pesanan milik pelanggan yang sedang login. */
    public function index(Request $r)
    {
        return Order::with(self::RELATIONS)
            ->where('user_id', $r->user()->id)
            ->latest()
            ->get()
            ->map(fn ($o) => $o->toApi())
            ->values();
    }

    /** GET /api/orders/{order} */
    public function show(Request $r, Order $order)
    {
        abort_unless($order->user_id === $r->user()->id || $r->user()->role === 'admin', 403, 'Bukan pesananmu');

        return $order->load(array_merge(self::RELATIONS, ['user']))->toApi();
    }

    /**
     * POST /api/orders : buat pesanan baru. Harga dihitung server.
     * Boleh JSON (tanpa berkas) atau multipart (dengan berkas).
     * Untuk multipart, kirim nilai ya/tidak sebagai 1 atau 0.
     */
    public function store(Request $r)
    {
        $berkas = 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:10240';

        $data = $r->validate([
            'service'      => 'required|in:Jahit Baju,Bordir Saja',
            'product'      => 'required|string|max:50',
            'fabric'       => 'nullable|string|max:100',
            'bsize'        => 'nullable|string|max:20',
            'note'         => 'nullable|string|max:1000',
            'text'         => 'nullable|string|max:255',
            'bordir'       => 'nullable|boolean',
            'has_design'   => 'nullable|boolean',
            'own_material' => 'nullable|boolean',
            'item_qty'     => 'nullable|integer|min:0',
            'colors'       => 'nullable|array',
            'colors.*'     => 'string|max:50',
            'positions'    => 'nullable|array',
            'positions.*'  => 'string|max:50',
            'threads'      => 'nullable|array',
            'threads.*'    => 'string|max:50',
            'sizes'        => 'nullable|array',
            'sizes.*'      => 'array',
            'sizes.*.*'    => 'integer|min:0',
            'method'       => 'nullable|string|max:100',
            'proof'        => $berkas,
            'design'       => $berkas,
            'bordir_file'  => $berkas,
        ]);

        $service = $data['service'];
        $product = $data['product'];
        $jahit = $service === 'Jahit Baju';
        $colors = array_values($data['colors'] ?? []);
        $positions = array_values($data['positions'] ?? []);
        $threads = array_values($data['threads'] ?? []);
        $sizes = $data['sizes'] ?? [];
        $bsize = $data['bsize'] ?? '8 cm';
        $fabric = $data['fabric'] ?? 'Polyester';

        $calc = PriceCalculator::calculate([
            'service'      => $service,
            'product'      => $product,
            'fabric'       => $fabric,
            'bsize'        => $bsize,
            'bordir'       => $r->boolean('bordir'),
            'own_material' => $r->boolean('own_material'),
            'item_qty'     => $data['item_qty'] ?? 0,
            'colors'       => $colors,
            'positions'    => $positions,
            'sizes'        => $sizes,
        ]);

        if ($calc['qty'] < 1) {
            return response()->json(['message' => 'Jumlah pesanan harus lebih dari 0'], 422);
        }

        $kind = $calc['kind'];
        $hasProof = $r->hasFile('proof');

        if ($kind === 'bordir') {
            $detail = implode(', ', $positions) . ' · ' . $bsize . ' · benang ' . mb_strtolower(implode(' dan ', $threads));
            $sizeText = '';
        } else {
            $detail = $fabric . ' · ' . implode(', ', $colors)
                . ($calc['with_bordir'] ? ' · bordir ' . $bsize . ' (' . implode(', ', $positions) . ')' : '');
            $sizeText = implode(', ', PriceCalculator::sizesUsed($colors, $sizes));
        }

        $order = DB::transaction(function () use ($r, $data, $calc, $jahit, $service, $product, $fabric, $bsize, $colors, $positions, $threads, $detail, $sizeText, $hasProof) {
            $order = Order::create([
                'user_id'      => $r->user()->id,
                'title'        => $jahit ? $product : 'Bordir ' . $product,
                'product'      => $product,
                'service'      => $service,
                'fabric'       => $jahit ? $fabric : 'Bahan sendiri',
                'colors'       => implode(', ', $colors),
                'size_text'    => $sizeText,
                'bsize'        => $bsize,
                'positions'    => implode(', ', $positions),
                'threads'      => mb_strtolower(implode(', ', $threads)),
                'note'         => $data['note'] ?? null,
                'bordir_text'  => trim($data['text'] ?? ''),
                'detail'       => $detail,
                'with_bordir'  => $calc['with_bordir'],
                'has_design'   => $r->boolean('has_design'),
                'own_material' => $r->boolean('own_material'),
                'qty'          => $calc['qty'],
                'bahan_unit'   => $calc['bahan_unit'],
                'jahit_unit'   => $calc['jahit_unit'],
                'bordir_unit'  => $calc['bordir_unit'],
                'total'        => $calc['total'],
                'status'       => $hasProof ? 'menunggu_verifikasi' : 'menunggu_dp',
                'pay_method'   => $data['method'] ?? 'Transfer bank',
            ]);

            $order->update(['code' => 'BK-' . str_pad((string) $order->id, 4, '0', STR_PAD_LEFT)]);

            foreach ($calc['bahan_rows'] as $row) {
                $order->items()->create([
                    'size'        => $row['size'],
                    'fabric'      => $row['fabric'],
                    'qty'         => $row['qty'],
                    'meters'      => $row['meters'],
                    'price_per_m' => $row['price_per_m'],
                ]);
            }

            if ($r->hasFile('design')) {
                $f = $r->file('design');
                $order->files()->create([
                    'kind'          => 'design',
                    'path'          => $f->store('designs'),
                    'original_name' => $f->getClientOriginalName(),
                ]);
            }
            if ($r->hasFile('bordir_file')) {
                $f = $r->file('bordir_file');
                $order->files()->create([
                    'kind'          => 'bordir',
                    'path'          => $f->store('designs'),
                    'original_name' => $f->getClientOriginalName(),
                ]);
            }

            if ($hasProof) {
                $f = $r->file('proof');
                $order->payments()->create([
                    'type'       => 'dp',
                    'amount'     => intdiv($calc['total'], 2),
                    'method'     => $data['method'] ?? 'Transfer bank',
                    'proof_path' => $f->store('proofs'),
                    'status'     => 'pending',
                ]);
                Notify::admin($order, 'dp', 'DP masuk', $r->user()->name . ' mengirim bukti DP untuk ' . $order->title . ' (#' . $order->code . ').');
                Notify::customer($order, 'dp', 'Bukti pembayaran terkirim', $order->title . ' (#' . $order->code . '): admin akan memverifikasi maksimal 1 jam.');
            } else {
                Notify::customer($order, 'dp', 'Pesanan disimpan', $order->title . ' (#' . $order->code . ') menunggu DP. Bayar kapan saja untuk memulai produksi.');
            }

            return $order;
        });

        return response()->json($order->refresh()->load(self::RELATIONS)->toApi(), 201);
    }

    /** POST /api/orders/{order}/payments : kirim (ulang) bukti DP. */
    public function addPayment(Request $r, Order $order)
    {
        abort_unless($order->user_id === $r->user()->id, 403, 'Bukan pesananmu');

        if ($order->status !== 'menunggu_dp') {
            return response()->json(['message' => 'Pesanan ini tidak sedang menunggu DP'], 422);
        }

        $data = $r->validate([
            'method' => 'nullable|string|max:100',
            'proof'  => 'required|file|mimes:jpg,jpeg,png,webp,pdf|max:10240',
        ]);

        DB::transaction(function () use ($r, $order, $data) {
            $order->payments()->create([
                'type'       => 'dp',
                'amount'     => intdiv((int) $order->total, 2),
                'method'     => $data['method'] ?? $order->pay_method,
                'proof_path' => $r->file('proof')->store('proofs'),
                'status'     => 'pending',
            ]);

            $order->update([
                'status'     => 'menunggu_verifikasi',
                'pay_method' => $data['method'] ?? $order->pay_method,
            ]);

            Notify::admin($order, 'dp', 'DP masuk', $r->user()->name . ' mengirim bukti DP untuk ' . $order->title . ' (#' . $order->code . ').');
            Notify::customer($order, 'dp', 'Bukti pembayaran terkirim', $order->title . ' (#' . $order->code . '): admin akan memverifikasi maksimal 1 jam.');
        });

        return $order->fresh()->load(self::RELATIONS)->toApi();
    }

    /** POST /api/orders/{order}/revision : kirim desain (baru atau revisi) saat menunggu desain. */
    public function revision(Request $r, Order $order)
    {
        abort_unless($order->user_id === $r->user()->id, 403, 'Bukan pesananmu');

        if ($order->status !== 'menunggu_desain') {
            return response()->json(['message' => 'Pesanan ini tidak sedang menunggu desain'], 422);
        }

        $berkas = 'file|mimes:jpg,jpeg,png,webp,pdf|max:10240';
        $r->validate([
            'design'      => 'required_without:bordir_file|' . $berkas,
            'bordir_file' => 'required_without:design|' . $berkas,
        ]);

        DB::transaction(function () use ($r, $order) {
            foreach (['design' => 'design', 'bordir_file' => 'bordir'] as $field => $kind) {
                if ($r->hasFile($field)) {
                    $f = $r->file($field);
                    $order->files()->create([
                        'kind'          => $kind,
                        'path'          => $f->store('designs'),
                        'original_name' => $f->getClientOriginalName(),
                    ]);
                }
            }

            $order->update(['has_design' => true, 'revisi' => false, 'revisi_note' => null]);

            Notify::admin($order, 'photo', 'Desain revisi masuk', $r->user()->name . ' mengirim desain baru untuk ' . $order->title . ' (#' . $order->code . ').');
        });

        return $order->fresh()->load(self::RELATIONS)->toApi();
    }

    /** POST /api/orders/{order}/payoff : kirim bukti pelunasan sisa pembayaran. */
    public function payoff(Request $r, Order $order)
    {
        abort_unless($order->user_id === $r->user()->id, 403, 'Bukan pesananmu');

        $data = $r->validate([
            'method' => 'nullable|string|max:100',
            'proof'  => 'required|file|mimes:jpg,jpeg,png,webp,pdf|max:10240',
        ]);

        $order->load('payments');
        $paid = (int) $order->payments->where('status', 'verified')->sum('amount');
        $remaining = (int) $order->total - $paid;

        if ($paid <= 0) {
            return response()->json(['message' => 'DP belum terverifikasi'], 422);
        }
        if ($remaining <= 0) {
            return response()->json(['message' => 'Pesanan ini sudah lunas'], 422);
        }
        if ($order->payments->where('type', 'pelunasan')->where('status', 'pending')->isNotEmpty()) {
            return response()->json(['message' => 'Bukti pelunasan sudah dikirim, menunggu admin'], 422);
        }

        DB::transaction(function () use ($r, $order, $data, $remaining) {
            $order->payments()->create([
                'type'       => 'pelunasan',
                'amount'     => $remaining,
                'method'     => $data['method'] ?? $order->pay_method,
                'proof_path' => $r->file('proof')->store('proofs'),
                'status'     => 'pending',
            ]);

            Notify::admin($order, 'dp', 'Pelunasan masuk', $r->user()->name . ' mengirim bukti pelunasan untuk ' . $order->title . ' (#' . $order->code . ').');
            Notify::customer($order, 'dp', 'Bukti pelunasan terkirim', $order->title . ' (#' . $order->code . '): admin akan memverifikasi pelunasanmu.');
        });

        return $order->fresh()->load(self::RELATIONS)->toApi();
    }
}
