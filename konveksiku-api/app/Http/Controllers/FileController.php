<?php

namespace App\Http\Controllers;

use App\Models\Order;
use App\Models\OrderFile;
use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;

class FileController extends Controller
{
    /** Hanya pemilik pesanan atau admin yang boleh melihat berkas. */
    private function allow(Request $r, Order $order): void
    {
        abort_unless(
            $r->user()->role === 'admin' || $order->user_id === $r->user()->id,
            403,
            'Tidak boleh melihat berkas ini'
        );
    }

    /** GET /api/payments/{payment}/proof : bukti transfer. */
    public function proof(Request $r, Payment $payment)
    {
        $this->allow($r, $payment->order);
        abort_unless($payment->proof_path && Storage::exists($payment->proof_path), 404, 'Berkas tidak ada');

        return Storage::response($payment->proof_path);
    }

    /** GET /api/order-files/{file} : desain atau foto progress. */
    public function file(Request $r, OrderFile $file)
    {
        $this->allow($r, $file->order);
        abort_unless(Storage::exists($file->path), 404, 'Berkas tidak ada');

        return Storage::response($file->path);
    }

    /** GET /api/chat-files/{id} : lampiran chat. Hanya pelanggan pemilik percakapan atau admin. */
    public function chatFile(Request $r, int $id)
    {
        $m = DB::table('chat_messages')->where('id', $id)->first();
        abort_unless($m && $m->file_path, 404, 'Berkas tidak ada');
        abort_unless(
            $r->user()->role === 'admin' || (int) $m->customer_id === $r->user()->id,
            403,
            'Tidak boleh melihat berkas ini'
        );
        abort_unless(Storage::exists($m->file_path), 404, 'Berkas tidak ada');

        return Storage::response($m->file_path);
    }
}
