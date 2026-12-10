<?php

namespace App\Http\Controllers;

use App\Support\Notify;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

/**
 * Satu percakapan per pelanggan. Pesan "belum dibaca" oleh penerimanya:
 * admin membaca pesan pelanggan, pelanggan membaca pesan admin.
 */
class ChatController extends Controller
{
    private const FILE_RULE = 'nullable|file|mimes:jpg,jpeg,png,webp,gif,pdf|max:10240';

    private function format(object $m): array
    {
        $ext = strtolower(pathinfo((string) $m->file_name, PATHINFO_EXTENSION));

        return [
            'id'         => (int) $m->id,
            'text'       => $m->text ?? '',
            'from_admin' => (bool) $m->from_admin,
            'file_name'  => $m->file_name,
            'file_url'   => $m->file_path ? url('/api/chat-files/' . $m->id) : null,
            'is_image'   => $m->file_path && in_array($ext, ['png', 'jpg', 'jpeg', 'webp', 'gif'], true),
            'read'       => $m->read_at !== null,
            'at'         => Carbon::parse($m->created_at)->toIso8601String(),
        ];
    }

    private function thread(int $customerId)
    {
        return DB::table('chat_messages')
            ->where('customer_id', $customerId)
            ->orderBy('id')
            ->get()
            ->map(fn ($m) => $this->format($m))
            ->values();
    }

    /** Jumlah pesan yang belum dibaca penerimanya. asAdmin = true: pesan dari pelanggan. */
    private function unread(int $customerId, bool $asAdmin): int
    {
        return DB::table('chat_messages')
            ->where('customer_id', $customerId)
            ->whereNull('read_at')
            ->where('from_admin', ! $asAdmin)
            ->count();
    }

    /** Simpan satu pesan, mengembalikan id-nya. */
    private function store(Request $r, int $customerId, bool $fromAdmin): int
    {
        $data = $r->validate([
            'text' => 'nullable|string|max:2000',
            'file' => self::FILE_RULE,
        ]);

        $text = trim($data['text'] ?? '');
        abort_if($text === '' && ! $r->hasFile('file'), 422, 'Tulis pesan atau lampirkan berkas');

        $path = null;
        $name = null;
        if ($r->hasFile('file')) {
            $f = $r->file('file');
            $path = $f->store('chat');
            $name = $f->getClientOriginalName();
        }

        return DB::table('chat_messages')->insertGetId([
            'customer_id' => $customerId,
            'from_admin'  => $fromAdmin,
            'text'        => $text !== '' ? $text : null,
            'file_path'   => $path,
            'file_name'   => $name,
            'created_at'  => now(),
            'updated_at'  => now(),
        ]);
    }

    private function customerOrFail(int $customerId): object
    {
        $c = DB::table('users')->where('id', $customerId)->where('role', 'customer')->first();
        abort_unless($c, 404, 'Pelanggan tidak ditemukan');

        return $c;
    }

    // ---------- Pelanggan ----------

    /** GET /api/chat : percakapanku dengan admin. */
    public function mine(Request $r)
    {
        $id = $r->user()->id;

        return [
            'unread'   => $this->unread($id, false),
            'messages' => $this->thread($id),
        ];
    }

    /** POST /api/chat : kirim pesan ke admin. Boleh menyertakan order_id agar admin tahu pesanan mana. */
    public function sendMine(Request $r)
    {
        $user = $r->user();
        $r->validate(['order_id' => 'nullable|integer']);

        $order = null;
        if ($r->filled('order_id')) {
            $order = DB::table('orders')->where('id', $r->input('order_id'))->where('user_id', $user->id)->first();
            abort_unless($order, 422, 'Pesanan tidak ditemukan');
        }

        $id = $this->store($r, $user->id, false);
        $m = DB::table('chat_messages')->where('id', $id)->first();

        $preview = $m->text ?? $m->file_name ?? 'Berkas';
        Notify::admin(
            $order ? (int) $order->id : null,
            'chat',
            'Pesan baru dari ' . $user->name,
            $order ? $order->title . ' (#' . $order->code . '): ' . $preview : $preview
        );

        return response()->json($this->format($m), 201);
    }

    /** POST /api/chat/read : tandai pesan admin sudah dibaca. */
    public function readMine(Request $r)
    {
        DB::table('chat_messages')
            ->where('customer_id', $r->user()->id)
            ->where('from_admin', true)
            ->whereNull('read_at')
            ->update(['read_at' => now(), 'updated_at' => now()]);

        return ['unread' => 0];
    }

    // ---------- Admin ----------

    /** GET /api/admin/chats : daftar percakapan, yang terbaru di atas. */
    public function threads()
    {
        $rows = DB::table('chat_messages')
            ->join('users', 'users.id', '=', 'chat_messages.customer_id')
            ->groupBy('chat_messages.customer_id', 'users.name', 'users.phone')
            ->orderByDesc('last_id')
            ->get([
                'chat_messages.customer_id',
                'users.name',
                'users.phone',
                DB::raw('MAX(chat_messages.id) as last_id'),
                DB::raw('SUM(CASE WHEN chat_messages.from_admin = 0 AND chat_messages.read_at IS NULL THEN 1 ELSE 0 END) as unread'),
            ]);

        $threads = $rows->map(function ($row) {
            $last = DB::table('chat_messages')->where('id', $row->last_id)->first();

            return [
                'customer' => ['id' => (int) $row->customer_id, 'name' => $row->name, 'phone' => $row->phone],
                'unread'   => (int) $row->unread,
                'last'     => $this->format($last),
            ];
        })->values();

        return [
            'unread'  => (int) $rows->sum('unread'),
            'threads' => $threads,
        ];
    }

    /** GET /api/admin/chats/{customer} : percakapan dengan satu pelanggan. */
    public function show(int $customer)
    {
        $c = $this->customerOrFail($customer);

        return [
            'customer' => ['id' => (int) $c->id, 'name' => $c->name, 'phone' => $c->phone],
            'unread'   => $this->unread($customer, true),
            'messages' => $this->thread($customer),
        ];
    }

    /** POST /api/admin/chats/{customer} : balas pelanggan. */
    public function sendAdmin(Request $r, int $customer)
    {
        $this->customerOrFail($customer);

        $id = $this->store($r, $customer, true);
        $m = DB::table('chat_messages')->where('id', $id)->first();

        Notify::toUser($customer, 'chat', 'Balasan dari admin', $m->text ?? $m->file_name ?? 'Berkas');

        return response()->json($this->format($m), 201);
    }

    /** POST /api/admin/chats/{customer}/read : tandai pesan pelanggan sudah dibaca. */
    public function readAdmin(int $customer)
    {
        $this->customerOrFail($customer);

        DB::table('chat_messages')
            ->where('customer_id', $customer)
            ->where('from_admin', false)
            ->whereNull('read_at')
            ->update(['read_at' => now(), 'updated_at' => now()]);

        return ['unread' => 0];
    }
}
