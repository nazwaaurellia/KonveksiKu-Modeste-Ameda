<?php

namespace App\Models;

use App\Services\PriceCalculator;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Order extends Model
{
    protected $guarded = [];

    protected $casts = [
        'with_bordir'    => 'boolean',
        'has_design'     => 'boolean',
        'own_material'   => 'boolean',
        'revisi'         => 'boolean',
        'goods_received' => 'boolean',
        'stock_used'     => 'boolean',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(OrderItem::class);
    }

    public function files(): HasMany
    {
        return $this->hasMany(OrderFile::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function kind(): string
    {
        return PriceCalculator::kindOf($this->service, $this->product);
    }

    /** Tahap produksi sesuai jenis pesanan. */
    public function prodSteps(): array
    {
        switch ($this->kind()) {
            case 'bordir':
                return ['Dibordir'];
            case 'topi':
            case 'dasi':
            case 'hijab':
                return ['Diproduksi'];
            case 'kaoskaki':
                return ['Dirajut'];
            default:
                return $this->with_bordir ? ['Dijahit', 'Dibordir'] : ['Dijahit'];
        }
    }

    /** Seluruh langkah yang dilihat pelanggan di halaman Lacak. */
    public function steps(): array
    {
        return array_merge(
            ['Pesanan diterima', 'DP terverifikasi'],
            $this->kind() === 'bordir' ? ['Barang diterima'] : [],
            ['Desain disetujui'],
            $this->prodSteps(),
            ['Selesai', 'Siap diambil']
        );
    }

    public function stepCount(): int
    {
        return count($this->steps());
    }

    public function currentStage(): int
    {
        return max(0, min((int) $this->prod_stage, count($this->prodSteps()) - 1));
    }

    /** Jumlah langkah yang sudah selesai. */
    public function step(): int
    {
        return match ($this->status) {
            'menunggu_dp', 'menunggu_verifikasi' => 1,
            'menunggu_desain' => 2,
            'dibordir' => ($this->kind() === 'bordir' ? 4 : 3) + $this->currentStage(),
            'selesai' => $this->stepCount() - 1,
            'diambil' => $this->stepCount(),
            default => 0,
        };
    }

    public function label(): string
    {
        return match ($this->status) {
            'menunggu_dp' => 'Menunggu DP',
            'menunggu_verifikasi' => 'Verifikasi DP',
            'menunggu_desain' => $this->revisi
                ? 'Perlu revisi'
                : ($this->kind() === 'bordir' ? 'Menunggu barang' : 'Menunggu desain'),
            'dibordir' => $this->prodSteps()[$this->currentStage()],
            'selesai' => 'Selesai',
            'diambil' => 'Diambil',
            default => $this->status,
        };
    }

    /** Pelanggan pemilik pesanan: akun terdaftar, atau nama saja untuk pesanan yang dibuat admin di toko. */
    public function customerInfo(): ?array
    {
        $u = $this->relationLoaded('user') ? $this->user : null;

        if ($u) {
            return ['id' => $u->id, 'name' => $u->name, 'phone' => $u->phone];
        }

        return $this->customer_name
            ? ['id' => null, 'name' => $this->customer_name, 'phone' => null]
            : null;
    }

    /** Bentuk data yang dikirim ke aplikasi. Muat relasi items, files, payments (dan user) dulu. */
    public function toApi(): array
    {
        $total = (int) $this->total;
        $paid = (int) $this->payments->where('status', 'verified')->sum('amount');

        return [
            'id'             => $this->id,
            'code'           => $this->code,
            'customer'       => $this->customerInfo(),
            'customer_name'  => $this->customerInfo()['name'] ?? null,
            'title'          => $this->title,
            'product'        => $this->product,
            'service'        => $this->service,
            'kind'           => PriceCalculator::kindOf($this->service, $this->product),
            'fabric'         => $this->fabric,
            'colors'         => $this->colors,
            'size_text'      => $this->size_text,
            'bsize'          => $this->bsize,
            'positions'      => $this->positions,
            'threads'        => $this->threads,
            'note'           => $this->note,
            'bordir_text'    => $this->bordir_text,
            'detail'         => $this->detail,
            'with_bordir'    => $this->with_bordir,
            'has_design'     => $this->has_design,
            'own_material'   => $this->own_material,
            'qty'            => (int) $this->qty,
            'bahan_unit'     => (int) $this->bahan_unit,
            'jahit_unit'     => (int) $this->jahit_unit,
            'bordir_unit'    => (int) $this->bordir_unit,
            'total'          => $total,
            'dp'             => intdiv($total, 2),
            'paid'           => $paid,
            'remaining'      => $total - $paid,
            'status'         => $this->status,
            'label'          => $this->label(),
            'step'           => $this->step(),
            'step_count'     => $this->stepCount(),
            'steps'          => $this->steps(),
            'progress'       => round($this->step() / $this->stepCount(), 4),
            'prod_stage'     => (int) $this->prod_stage,
            'revisi'         => $this->revisi,
            'revisi_note'    => $this->revisi_note,
            'operator'       => $this->operator,
            'goods_received' => $this->goods_received,
            'pay_method'     => $this->pay_method,
            'payoff_pending' => $this->payments->where('type', 'pelunasan')->where('status', 'pending')->isNotEmpty(),
            'created_at'     => $this->created_at?->toIso8601String(),
            'items'          => $this->items->map(fn ($i) => [
                'size'        => $i->size,
                'fabric'      => $i->fabric,
                'qty'         => (int) $i->qty,
                'meters'      => (float) $i->meters,
                'price_per_m' => (int) $i->price_per_m,
            ])->values(),
            'files'          => $this->files->map(fn ($f) => [
                'id'    => $f->id,
                'kind'  => $f->kind,
                'stage' => $f->stage,
                'name'  => $f->original_name,
                'url'   => url('/api/order-files/' . $f->id),
            ])->values(),
            'payments'       => $this->payments->map(fn ($p) => [
                'id'          => $p->id,
                'type'        => $p->type,
                'amount'      => (int) $p->amount,
                'method'      => $p->method,
                'status'      => $p->status,
                'note'        => $p->note,
                'proof_url'   => $p->proof_path ? url('/api/payments/' . $p->id . '/proof') : null,
                'verified_at' => $p->verified_at?->toIso8601String(),
                'created_at'  => $p->created_at?->toIso8601String(),
            ])->values(),
        ];
    }
}
