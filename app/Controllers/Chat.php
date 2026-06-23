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
        
        $kegiatan = $db->table('kegiatan')->where('id', $kegiatan_id)->get()->getRowArray();
        $isFinished = false;
        if ($kegiatan) {
            $jadwal_str = $kegiatan['jadwal'];
            $waktu_selesai = $kegiatan['waktu_selesai'] ?? 'Sampai Selesai';
            try {
                $now = new \DateTime('now', new \DateTimeZone('Asia/Jakarta'));
                $jadwal_dt = new \DateTime($jadwal_str, new \DateTimeZone('Asia/Jakarta'));
                $end_dt = clone $jadwal_dt;
                
                if ($waktu_selesai === 'Sampai Selesai' || empty($waktu_selesai)) {
                    $end_dt->modify('+3 hours');
                } else {
                    if (preg_match('/(\d{2}):(\d{2})/', $waktu_selesai, $matches)) {
                        $end_dt->setTime((int)$matches[1], (int)$matches[2], 0);
                        if ($end_dt < $jadwal_dt) {
                            $end_dt->modify('+1 day');
                        }
                    } else {
                        $end_dt->modify('+3 hours');
                    }
                }
                
                if ($end_dt < $now) {
                    $isFinished = true;
                }
            } catch (\Exception $e) {
                // ignore
            }
        }
        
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
            "total_participants" => (int)$p_count['total'],
            "is_finished" => $isFinished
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
                        "id" => (int)$db->insertID(),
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
