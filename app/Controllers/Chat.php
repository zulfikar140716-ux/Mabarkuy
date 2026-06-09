<?php

namespace App\Controllers;

use CodeIgniter\RESTful\ResourceController;

class Chat extends ResourceController
{
    public function read($kegiatan_id = null)
    {
        if (empty($kegiatan_id)) {
            return $this->respond(["message" => "Parameter kegiatan_id diperlukan."], 400);
        }
        
        $db = \Config\Database::connect();
        $kegiatan_id = (int)$kegiatan_id;
        
        $query = $db->query("
            SELECT cm.id, cm.message, cm.created_at, cm.user_id, u.nama as sender_nama, u.foto_profil
            FROM chat_messages cm
            JOIN users u ON cm.user_id = u.id
            WHERE cm.kegiatan_id = ?
            ORDER BY cm.created_at ASC
        ", [$kegiatan_id]);
        
        $messages = $query->getResultArray();
        
        foreach ($messages as &$row) {
            $row['id'] = (int)$row['id'];
            $row['user_id'] = (int)$row['user_id'];
            $row['foto_profil'] = $row['foto_profil'] ?? '';
        }
        
        $p_query = $db->query("SELECT COUNT(*) as total FROM participants WHERE kegiatan_id = ?", [$kegiatan_id]);
        $p_count = $p_query->getRowArray();
        
        return $this->respond([
            "messages" => $messages,
            "total_participants" => (int)$p_count['total']
        ], 200);
    }
    
    public function send()
    {
        $json = $this->request->getJSON();
        if (!empty($json->kegiatan_id) && !empty($json->user_id) && !empty($json->message)) {
            $db = \Config\Database::connect();
            $kegiatan_id = (int)$json->kegiatan_id;
            $user_id = (int)$json->user_id;
            $message = htmlspecialchars(strip_tags($json->message));
            
            $exists = $db->table('participants')->where('kegiatan_id', $kegiatan_id)->where('user_id', $user_id)->countAllResults();
            
            if ($exists === 0) {
                return $this->respond(["message" => "Anda harus bergabung terlebih dahulu untuk mengirim pesan."], 403);
            }
            
            if ($db->table('chat_messages')->insert(['kegiatan_id' => $kegiatan_id, 'user_id' => $user_id, 'message' => $message])) {
                $user = $db->table('users')->where('id', $user_id)->get()->getRowArray();
                
                return $this->respondCreated([
                    "message" => "Pesan terkirim.",
                    "chat" => [
                        "id" => (int)$msg_id,
                        "kegiatan_id" => $kegiatan_id,
                        "user_id" => $user_id,
                        "sender_nama" => $user['nama'] ?? 'User',
                        "foto_profil" => $user['foto_profil'] ?? '',
                        "message" => $message,
                        "created_at" => date('Y-m-d H:i:s')
                    ]
                ]);
            } else {
                return $this->respond(["message" => "Gagal mengirim pesan."], 503);
            }
        }
        return $this->respond(["message" => "Data tidak lengkap. Butuh: kegiatan_id, user_id, message."], 400);
    }
}
