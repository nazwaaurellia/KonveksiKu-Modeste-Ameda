<?php

namespace App\Http\Controllers;

use App\Services\StockService;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class StockController extends Controller
{
    private function item(int $id): object
    {
        $item = DB::table('stock_items')->where('id', $id)->first();
        abort_unless($item, 404, 'Barang tidak ditemukan');

        return $item;
    }

    private function format(object $i, bool $withHistory = false): array
    {
        $qty = (int) $i->qty;
        $min = (int) $i->min;

        $a = [
            'id'     => (int) $i->id,
            'name'   => $i->name,
            'cat'    => $i->cat,
            'unit'   => $i->unit,
            'qty'    => $qty,
            'min'    => $min,
            'notify' => (bool) $i->notify,
            'low'    => $qty < $min,
            'empty'  => $qty <= 0 && $min > 0,
        ];

        if ($withHistory) {
            $a['history'] = DB::table('stock_moves')
                ->leftJoin('orders', 'orders.id', '=', 'stock_moves.order_id')
                ->where('stock_moves.stock_item_id', $i->id)
                ->orderByDesc('stock_moves.id')
                ->limit(100)
                ->get([
                    'stock_moves.kind', 'stock_moves.reason', 'stock_moves.note', 'stock_moves.delta', 'stock_moves.after',
                    'stock_moves.created_at', 'stock_moves.order_id', 'orders.code as order_code',
                ])
                ->map(fn ($m) => [
                    'kind'       => $m->kind,
                    'reason'     => $m->reason,
                    'note'       => $m->note,
                    'delta'      => (int) $m->delta,
                    'after'      => (int) $m->after,
                    'order_id'   => $m->order_id ? (int) $m->order_id : null,
                    'order_code' => $m->order_code,
                    'at'         => Carbon::parse($m->created_at)->toIso8601String(),
                ])
                ->values();
        }

        return $a;
    }

    /** GET /api/admin/stock : semua barang. */
    public function index()
    {
        return DB::table('stock_items')->orderBy('cat')->orderBy('name')->get()
            ->map(fn ($i) => $this->format($i))
            ->values();
    }

    /** GET /api/admin/stock/{id} : satu barang beserta riwayat. */
    public function show(int $id)
    {
        return $this->format($this->item($id), true);
    }

    /** POST /api/admin/stock : tambah barang baru. */
    public function store(Request $r)
    {
        $data = $r->validate([
            'name'   => 'required|string|max:100',
            'cat'    => 'required|in:Kain,Benang bordir,Aksesori',
            'unit'   => 'required|string|max:20',
            'qty'    => 'nullable|integer|min:0',
            'min'    => 'nullable|integer|min:0',
            'notify' => 'nullable|boolean',
        ]);

        $qty = (int) ($data['qty'] ?? 0);

        $id = DB::transaction(function () use ($data, $qty, $r) {
            $id = DB::table('stock_items')->insertGetId([
                'name'       => $data['name'],
                'cat'        => $data['cat'],
                'unit'       => $data['unit'],
                'qty'        => $qty,
                'min'        => (int) ($data['min'] ?? 0),
                'notify'     => $r->has('notify') ? $r->boolean('notify') : true,
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            if ($qty > 0) {
                DB::table('stock_moves')->insert([
                    'stock_item_id' => $id,
                    'kind'          => 'Stok masuk',
                    'delta'         => $qty,
                    'after'         => $qty,
                    'reason'        => 'Stok awal',
                    'created_at'    => now(),
                    'updated_at'    => now(),
                ]);
            }

            return $id;
        });

        return response()->json($this->format($this->item($id), true), 201);
    }

    /** PUT /api/admin/stock/{id} : ubah nama, satuan, kategori, batas minimum, atau notifikasi. */
    public function update(Request $r, int $id)
    {
        $this->item($id);

        $data = $r->validate([
            'name'   => 'sometimes|string|max:100',
            'cat'    => 'sometimes|in:Kain,Benang bordir,Aksesori',
            'unit'   => 'sometimes|string|max:20',
            'min'    => 'sometimes|integer|min:0',
            'notify' => 'sometimes|boolean',
        ]);

        if (isset($data['notify'])) {
            $data['notify'] = $r->boolean('notify');
        }

        if (! empty($data)) {
            DB::table('stock_items')->where('id', $id)->update($data + ['updated_at' => now()]);
        }

        return $this->format($this->item($id), true);
    }

    /** POST /api/admin/stock/{id}/in : stok masuk. reason: Pembelian / Dikembalikan. */
    public function stockIn(Request $r, int $id)
    {
        $item = $this->item($id);

        $data = $r->validate([
            'qty'    => 'required|integer|min:1',
            'reason' => 'required|in:Pembelian,Dikembalikan',
        ]);

        StockService::stockIn((int) $item->id, (int) $data['qty'], $data['reason']);

        return $this->format($this->item($id), true);
    }

    /**
     * POST /api/admin/stock/{id}/out : stok keluar.
     * reason "Dipakai pesanan" WAJIB menyertakan order_id (disimpan terpisah dari reason).
     * reason "Rusak" boleh disertai note.
     */
    public function stockOut(Request $r, int $id)
    {
        $item = $this->item($id);

        $data = $r->validate([
            'qty'      => 'required|integer|min:1',
            'reason'   => 'required|in:Dipakai pesanan,Rusak',
            'order_id' => 'required_if:reason,Dipakai pesanan|nullable|integer|exists:orders,id',
            'note'     => 'nullable|string|max:150',
        ]);

        if ((int) $item->qty <= 0) {
            return response()->json(['message' => 'Stok sudah habis'], 422);
        }

        $reason = $data['reason'];
        $orderId = null;
        $note = null;

        if ($reason === 'Dipakai pesanan') {
            $orderId = (int) $data['order_id'];
        } elseif (trim($data['note'] ?? '') !== '') {
            $note = trim($data['note']);
        }

        StockService::out((int) $item->id, (int) $data['qty'], $reason, $orderId, $note);

        return $this->format($this->item($id), true);
    }

    /** POST /api/admin/stock/{id}/correct : samakan stok dengan hasil hitung fisik. */
    public function correct(Request $r, int $id)
    {
        $item = $this->item($id);

        $data = $r->validate([
            'qty'    => 'required|integer|min:0',
            'reason' => 'nullable|string|max:150',
        ]);

        $reason = trim($data['reason'] ?? '');

        StockService::correct((int) $item->id, (int) $data['qty'], $reason !== '' ? $reason : 'Hitung fisik');

        return $this->format($this->item($id), true);
    }
}
