<?php

namespace App\Libraries;

use Ratchet\MessageComponentInterface;
use Ratchet\ConnectionInterface;
use CodeIgniter\Database\Config;

class ChatServer implements MessageComponentInterface
{
    protected $clients;

    public function __construct()
    {
        $this->clients = new \SplObjectStorage;
    }

    public function onOpen(ConnectionInterface $conn)
    {
        // Menyimpan koneksi baru
        $this->clients->attach($conn);
        echo "Koneksi baru! ({$conn->resourceId})\n";
    }

    public function onMessage(ConnectionInterface $from, $msg)
    {
        // Parse message: {"kegiatan_id": 1, "user_id": 2, "message": "hello"}
        $data = json_decode($msg, true);
        if ($data && isset($data['kegiatan_id'], $data['user_id'], $data['message'])) {
            
            // Broadcast ke semua klien (di aplikasi nyata, bisa difilter berdasarkan kegiatan_id)
            $db = \Config\Database::connect();
            $user = $db->table('users')->where('id', $data['user_id'])->get()->getRow();
            $senderNama = $user ? $user->nama : 'User';
            $fotoProfil = $user ? ($user->foto_profil ?? '') : '';
            
            $payload = json_encode([
                'id' => isset($data['id']) ? (int)$data['id'] : null,
                'kegiatan_id' => (int)$data['kegiatan_id'],
                'user_id' => (int)$data['user_id'],
                'sender_nama' => $senderNama,
                'foto_profil' => $fotoProfil,
                'message' => htmlspecialchars(strip_tags($data['message'])),
                'created_at' => isset($data['created_at']) ? $data['created_at'] : date('Y-m-d H:i:s')
            ]);
            
            foreach ($this->clients as $client) {
                // if ($from !== $client) { // Uncomment jika tidak ingin mengirim balik ke pengirim
                $client->send($payload);
                // }
            }
        }
    }

    public function onClose(ConnectionInterface $conn)
    {
        // Koneksi ditutup
        $this->clients->detach($conn);
        echo "Koneksi {$conn->resourceId} telah terputus\n";
    }

    public function onError(ConnectionInterface $conn, \Exception $e)
    {
        echo "Terjadi error: {$e->getMessage()}\n";
        $conn->close();
    }
}
