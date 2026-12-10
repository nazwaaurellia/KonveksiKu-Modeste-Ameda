<?php

namespace App\Http\Controllers;

use App\Models\Order;
use App\Models\Payment;
use App\Services\PriceCalculator;
use App\Services\StockService;
use App\Support\Notify;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AdminOrderController extends Controller
{
    private const RELATIONS = ['user', 'items', 'files', 'payments'];

    private function out(Order $order): array
    {
        return $order->fresh()->load(self::RELATIONS)->toApi();
    }

    /** GET /api/admin/orders : semua pesanan. Filter opsional: ?status=menunggu_verifikasi */
    public function index(Request $r)
    {
        $q = Order::with(self::RELATIONS)->latest();

        if ($r->filled('status')) {
            $q->where('status', $r->query('status'));
        }
        if ($r->filled('customer_id')) {
            $q->where('user_id', (int) $r->query('customer_id'));
        }
        if ($r->filled('customer_name')) {
            $q->where('customer_name', $r->query('customer_name'));
        }

        return $q->get()->map(fn ($o) => $o->toApi())->values();
    }

    /**
     * POST /api/admin/orders : pesanan bordir untuk pelanggan yang datang ke toko (tanpa akun).
     * DP dianggap sudah dibayar tunai.
     */
    public function store(Request $r)
    {
        $data = $r->validate([
            'customer' => 'required|string|max:100',
            'product'  => 'required|string|max:50',
            'bsize'    => 'required|string|max:20',
            'qty'      => 'required|integer|min:1|max:100000',
        ]);

        $calc = PriceCalculator::calculate([
            'service'  => 'Bordir Saja',
            'product'  => $data['product'],
            'bsize'    => $data['bsize'],
            'item_qty' => $data['qty'],
            'positions' => [],
            'colors'   => [],
            'sizes'    => [],
        ]);

        $order = DB::transaction(function () use ($data, $calc) {
            $order = Order::create([
                'user_id'       => null,
                'customer_name' => trim($data['customer']),
                'title'         => $data['product'],
                'product'       => $data['product'],
                'service'       => 'Bordir Saja',
                'fabric'        => 'Bahan sendiri',
                'bsize'         => $data['bsize'],
                'detail'        => $data['bsize'],
                'with_bordir'   => true,
                'qty'           => $calc['qty'],
                'bahan_unit'    => 0,
                'jahit_unit'    => 0,
                'bordir_unit'   => $calc['bordir_unit'],
                'total'         => $calc['total'],
                'status'        => 'menunggu_desain',
                'pay_method'    => 'Tunai',
            ]);

            $order->update(['code' => 'BK-' . str_pad((string) $order->id, 4, '0', STR_PAD_LEFT)]);

            $order->payments()->create([
                'type'        => 'dp',
                'amount'      => intdiv($calc['total'], 2),
                'method'      => 'Tunai',
                'status'      => 'verified',
                'verified_at' => now(),
            ]);

            return $order;
        });

        return response()->json($this->out($order), 201);
    }

    /** GET /api/admin/orders/{order} */
    public function show(Order $order)
    {
        return $this->out($order);
    }

    // ---------- Pembayaran ----------

    /** POST /api/admin/payments/{payment}/verify */
    public function verify(Payment $payment)
    {
        abort_unless($payment->status === 'pending', 422, 'Pembayaran ini sudah diproses');

        $order = $payment->order;

        DB::transaction(function () use ($payment, $order) {
            $payment->update(['status' => 'verified', 'verified_at' => now()]);

            if ($payment->type === 'dp') {
                $order->update(['status' => 'menunggu_desain']);
                Notify::customer($order, 'dp', 'DP terverifikasi', $order->title . ' (#' . $order->code . ') mulai diproses.');
            } else {
                $order->load('payments');
                $paid = (int) $order->payments->where('status', 'verified')->sum('amount');
                if ($paid >= (int) $order->total) {
                    Notify::customer($order, 'dp', 'Pembayaran lunas', $order->title . ' (#' . $order->code . '): pembayaran sudah lunas. Terima kasih.');
                }
            }
        });

        return $this->out($order);
    }

    /** POST /api/admin/payments/{payment}/reject */
    public function reject(Request $r, Payment $payment)
    {
        abort_unless($payment->status === 'pending', 422, 'Pembayaran ini sudah diproses');

        $data = $r->validate(['reason' => 'nullable|string|max:255']);
        $reason = trim($data['reason'] ?? '');
        $order = $payment->order;

        DB::transaction(function () use ($payment, $order, $reason) {
            $payment->update(['status' => 'rejected', 'note' => $reason !== '' ? $reason : null]);

            if ($payment->type === 'dp') {
                $order->update(['status' => 'menunggu_dp']);
            }

            Notify::customer(
                $order,
                'warn',
                'Bukti transfer ditolak',
                $order->title . ' (#' . $order->code . '): ' . ($reason !== '' ? $reason : 'bukti kurang jelas, silakan kirim ulang.')
            );
        });

        return $this->out($order);
    }

    // ---------- Desain dan produksi ----------

    /** POST /api/admin/orders/{order}/approve-design : desain disetujui, produksi dimulai. */
    public function approveDesign(Request $r, Order $order)
    {
        if ($order->status !== 'menunggu_desain') {
            return response()->json(['message' => 'Pesanan ini tidak sedang menunggu desain'], 422);
        }

        $data = $r->validate(['operator' => 'nullable|string|max:50']);

        DB::transaction(function () use ($order, $data) {
            $order->update([
                'revisi'         => false,
                'revisi_note'    => null,
                'operator'       => $data['operator'] ?? ($order->operator ?: 'Wawa'),
                'prod_stage'     => 0,
                'goods_received' => true,
                'status'         => 'dibordir',
            ]);

            StockService::consume($order);

            $tahap = $order->prodSteps()[0];
            Notify::customer($order, 'stage', 'Tahap berganti: ' . $tahap, $order->title . ' (#' . $order->code . ') sekarang dalam tahap ' . $tahap . '.');
        });

        return $this->out($order);
    }

    /** POST /api/admin/orders/{order}/request-revision : minta pelanggan kirim desain baru. */
    public function requestRevision(Request $r, Order $order)
    {
        if ($order->status !== 'menunggu_desain') {
            return response()->json(['message' => 'Pesanan ini tidak sedang menunggu desain'], 422);
        }

        $data = $r->validate(['reason' => 'nullable|string|max:255']);
        $reason = trim($data['reason'] ?? '');

        DB::transaction(function () use ($order, $reason) {
            $order->update(['revisi' => true, 'revisi_note' => $reason !== '' ? $reason : null]);

            Notify::customer(
                $order,
                'warn',
                'Desain perlu revisi',
                $order->title . ' (#' . $order->code . '): ' . ($reason !== '' ? $reason : 'admin meminta revisi desain.') . ' Kirim desain baru lewat halaman Lacak.'
            );
        });

        return $this->out($order);
    }

    /** POST /api/admin/orders/{order}/stage : pindah ke langkah tertentu (indeks pada steps). */
    public function stage(Request $r, Order $order)
    {
        if (! in_array($order->status, ['menunggu_desain', 'dibordir', 'selesai'], true)) {
            return response()->json(['message' => 'Tahap hanya bisa diubah setelah DP terverifikasi'], 422);
        }

        $n = $order->stepCount();
        $data = $r->validate([
            'stage'  => 'required|integer|min:2|max:' . ($n - 1),
            'note'   => 'nullable|string|max:255',
            'notify' => 'nullable|boolean',
        ]);
        $notify = $r->boolean('notify', true);

        $idx = (int) $data['stage'];
        $base = $order->kind() === 'bordir' ? 4 : 3;

        DB::transaction(function () use ($order, $idx, $n, $base, $data, $notify) {
            $update = [];
            if ($idx >= $n - 2) {
                $update['status'] = 'selesai';
            } elseif ($idx >= $base) {
                $update['status'] = 'dibordir';
                $update['prod_stage'] = $idx - $base;
            } else {
                $update['status'] = 'menunggu_desain';
            }
            if (empty($order->operator)) {
                $update['operator'] = 'Wawa';
            }
            $order->update($update);

            if (in_array($order->status, ['dibordir', 'selesai'], true)) {
                StockService::consume($order);
            }

            if ($notify) {
                $note = trim($data['note'] ?? '');
                $extra = $note !== '' ? ' ' . $note : '';
                if ($order->status === 'selesai') {
                    Notify::customer($order, 'ready', 'Pesanan siap diambil', $order->title . ' (#' . $order->code . ') sudah selesai. Silakan ambil di toko.' . $extra);
                } else {
                    $nama = $order->steps()[max(0, min($order->step(), $n - 1))];
                    Notify::customer($order, 'stage', 'Tahap berganti: ' . $nama, $order->title . ' (#' . $order->code . ') sekarang dalam tahap ' . $nama . '.' . $extra);
                }
            }
        });

        return $this->out($order);
    }

    /** POST /api/admin/orders/{order}/advance : lanjut ke tahap produksi berikutnya, atau selesai. */
    public function advance(Order $order)
    {
        if ($order->status !== 'dibordir') {
            return response()->json(['message' => 'Pesanan ini belum/tidak sedang dalam produksi'], 422);
        }

        DB::transaction(function () use ($order) {
            $steps = $order->prodSteps();

            if ($order->currentStage() < count($steps) - 1) {
                $order->update(['prod_stage' => $order->currentStage() + 1]);
                $tahap = $steps[$order->currentStage()];
                Notify::customer($order, 'stage', 'Tahap berganti: ' . $tahap, $order->title . ' (#' . $order->code . ') sekarang dalam tahap ' . $tahap . '.');
            } else {
                $order->update(['status' => 'selesai']);
                Notify::customer($order, 'ready', 'Pesanan siap diambil', $order->title . ' (#' . $order->code . ') sudah selesai. Silakan ambil di toko.');
            }
        });

        return $this->out($order);
    }

    /** POST /api/admin/orders/{order}/photos : foto progress (photos[], stage opsional). */
    public function photos(Request $r, Order $order)
    {
        $data = $r->validate([
            'photos'   => 'required|array|min:1|max:10',
            'photos.*' => 'file|mimes:jpg,jpeg,png,webp|max:10240',
            'stage'    => 'nullable|integer|min:0',
            'notify'   => 'nullable|boolean',
        ]);
        $notify = $r->boolean('notify', true);

        $n = $order->stepCount();
        $idx = max(0, min($n - 1, (int) ($data['stage'] ?? $order->step())));
        $files = $r->file('photos');

        DB::transaction(function () use ($order, $files, $idx, $notify) {
            foreach ($files as $f) {
                $order->files()->create([
                    'kind'          => 'progress',
                    'stage'         => $idx,
                    'path'          => $f->store('progress'),
                    'original_name' => $f->getClientOriginalName(),
                ]);
            }

            if ($notify) {
                Notify::customer(
                    $order,
                    'photo',
                    'Foto progress baru',
                    'Operator ' . ($order->operator ?: 'Wawa') . ' mengirim ' . count($files) . ' foto di tahap ' . $order->steps()[$idx] . ' untuk ' . $order->title . '.'
                );
            }
        });

        return $this->out($order);
    }

    // ---------- Pelunasan dan pengambilan ----------

    /** Lunasi sisa: bukti pelunasan yang menunggu disetujui, sisanya dicatat tunai. */
    private function settle(Order $order): void
    {
        $order->load('payments');

        abort_if(
            $order->payments->where('type', 'dp')->where('status', 'pending')->isNotEmpty(),
            422,
            'Verifikasi bukti DP dulu'
        );

        foreach ($order->payments->where('type', 'pelunasan')->where('status', 'pending') as $p) {
            $p->update(['status' => 'verified', 'verified_at' => now()]);
        }

        $order->load('payments');
        $paid = (int) $order->payments->where('status', 'verified')->sum('amount');
        $remaining = (int) $order->total - $paid;

        if ($remaining > 0) {
            $order->payments()->create([
                'type'        => 'pelunasan',
                'amount'      => $remaining,
                'method'      => $order->pay_method ?: 'Tunai',
                'status'      => 'verified',
                'verified_at' => now(),
            ]);
        }
    }

    /** POST /api/admin/orders/{order}/mark-paid : tandai lunas. */
    public function markPaid(Order $order)
    {
        DB::transaction(function () use ($order) {
            $this->settle($order);
            Notify::customer($order, 'dp', 'Pembayaran lunas', $order->title . ' (#' . $order->code . '): pembayaran sudah lunas. Terima kasih.');
        });

        return $this->out($order);
    }

    /** POST /api/admin/orders/{order}/picked-up : pesanan diambil (sekaligus melunasi sisa). */
    public function pickedUp(Order $order)
    {
        if ($order->status !== 'selesai') {
            return response()->json(['message' => 'Pesanan belum selesai'], 422);
        }

        DB::transaction(function () use ($order) {
            $this->settle($order);
            $order->update(['status' => 'diambil']);
        });

        return $this->out($order);
    }
}
