<?php

namespace App\Controllers;

use CodeIgniter\RESTful\ResourceController;

class Kegiatan extends ResourceController
{
    public function create()
    {
        $json = $this->request->getJSON();
        if (!empty($json->user_id) && !empty($json->judul) && !empty($json->deskripsi) && !empty($json->lokasi) && !empty($json->jadwal) && !empty($json->skill_level)) {
            $db = \Config\Database::connect();
            
            $data = [
                'user_id' => (int)$json->user_id,
                'judul' => htmlspecialchars(strip_tags($json->judul)),
                'deskripsi' => htmlspecialchars(strip_tags($json->deskripsi)),
                'kategori' => isset($json->kategori) ? htmlspecialchars(strip_tags($json->kategori)) : 'Badminton',
                'lokasi' => htmlspecialchars(strip_tags($json->lokasi)),
                'jadwal' => htmlspecialchars(strip_tags($json->jadwal)),
                'max_slot' => isset($json->max_slot) ? (int)$json->max_slot : 4,
                'skill_level' => htmlspecialchars(strip_tags($json->skill_level)),
                'foto_tempat' => !empty($json->foto_tempat) ? htmlspecialchars(strip_tags($json->foto_tempat)) : null,
                'tanggal_input' => date('Y-m-d H:i:s')
            ];
            
            if ($db->table('kegiatan')->insert($data)) {
                $kegiatan_id = $db->insertID();
                
                $db->table('participants')->insert([
                    'kegiatan_id' => $kegiatan_id,
                    'user_id' => $data['user_id']
                ]);
                
                return $this->respondCreated([
                    "message" => "Kegiatan mabar berhasil diposting.",
                    "kegiatan_id" => (int)$kegiatan_id
                ]);
            } else {
                return $this->respond(["message" => "Gagal memposting kegiatan."], 503);
            }
        }
        return $this->respond(["message" => "Data tidak lengkap. Butuh: user_id, judul, deskripsi, lokasi, jadwal."], 400);
    }
    
    public function read()
    {
        $db = \Config\Database::connect();
        $query = $db->query("
            SELECT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.tanggal_input, k.user_id,
                 u.nama as host_nama,
                 u.foto_profil as host_foto,
                 (SELECT COUNT(*) FROM participants p WHERE p.kegiatan_id = k.id) as jumlah_peserta
            FROM kegiatan k
            LEFT JOIN users u ON k.user_id = u.id
            ORDER BY k.jadwal ASC
        ");
        
        $results = $query->getResultArray();
        
        if (count($results) > 0) {
            $data = [];
            foreach ($results as $row) {
                $p_query = $db->query("SELECT u.id, u.nama, u.foto_profil FROM participants p JOIN users u ON p.user_id = u.id WHERE p.kegiatan_id = ?", [$row['id']]);
                $peserta = $p_query->getResultArray();
                
                $row['id'] = (int)$row['id'];
                $row['max_slot'] = (int)$row['max_slot'];
                $row['jumlah_peserta'] = (int)$row['jumlah_peserta'];
                $row['host_id'] = (int)$row['user_id'];
                $row['host_foto'] = $row['host_foto'] ?? '';
                $row['peserta'] = $peserta;
                unset($row['user_id']);
                
                $data[] = $row;
            }
            return $this->respond(["data" => $data], 200);
        }
        return $this->respond(["data" => [], "message" => "Belum ada kegiatan mabar."], 200);
    }
    
    public function join()
    {
        $json = $this->request->getJSON();
        $method = $this->request->getMethod();
        
        if ($method === 'POST' || $method === 'post') {
            if (empty($json->kegiatan_id) || empty($json->user_id)) {
                return $this->respond(["message" => "Data tidak lengkap. Butuh: kegiatan_id, user_id."], 400);
            }
            
            $db = \Config\Database::connect();
            $kegiatan_id = (int)$json->kegiatan_id;
            $user_id = (int)$json->user_id;
            
            $info = $db->query("SELECT k.max_slot, (SELECT COUNT(*) FROM participants p WHERE p.kegiatan_id = k.id) as joined FROM kegiatan k WHERE k.id = ?", [$kegiatan_id])->getRow();
            
            if (!$info) {
                return $this->respond(["message" => "Kegiatan tidak ditemukan."], 404);
            }
            
            if ((int)$info->joined >= (int)$info->max_slot) {
                return $this->respond(["message" => "Slot sudah penuh."], 400);
            }
            
            try {
                $db->table('participants')->insert(['kegiatan_id' => $kegiatan_id, 'user_id' => $user_id]);
                return $this->respondCreated(["message" => "Berhasil bergabung ke kegiatan."]);
            } catch (\Exception $e) {
                if (strpos($e->getMessage(), 'Duplicate entry') !== false) {
                    return $this->respond(["message" => "Anda sudah bergabung di kegiatan ini."], 400);
                }
                return $this->respond(["message" => "Gagal bergabung. " . $e->getMessage()], 503);
            }
        } elseif ($method === 'DELETE' || $method === 'delete') {
            if (empty($json->kegiatan_id) || empty($json->user_id)) {
                return $this->respond(["message" => "Data tidak lengkap. Butuh: kegiatan_id, user_id."], 400);
            }
            
            $db = \Config\Database::connect();
            $kegiatan_id = (int)$json->kegiatan_id;
            $user_id = (int)$json->user_id;
            
            $db->table('participants')->where('kegiatan_id', $kegiatan_id)->where('user_id', $user_id)->delete();
            
            if ($db->affectedRows() > 0) {
                return $this->respond(["message" => "Berhasil keluar dari kegiatan."], 200);
            } else {
                return $this->respond(["message" => "Anda belum bergabung di kegiatan ini."], 404);
            }
        }
        return $this->respond(["message" => "Method not allowed."], 405);
    }
    
    public function my_activities($user_id = null)
    {
        if (empty($user_id)) {
            return $this->respond(["message" => "Parameter user_id diperlukan."], 400);
        }
        
        $db = \Config\Database::connect();
        $user_id = (int)$user_id;
        
        $query = $db->query("
            SELECT DISTINCT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.tanggal_input, k.user_id,
                 u.nama as host_nama,
                 (SELECT COUNT(*) FROM participants p WHERE p.kegiatan_id = k.id) as jumlah_peserta,
                 CASE WHEN k.user_id = ? THEN 1 ELSE 0 END as is_host
            FROM kegiatan k
            LEFT JOIN users u ON k.user_id = u.id
            LEFT JOIN participants p2 ON k.id = p2.kegiatan_id AND p2.user_id = ?
            WHERE k.user_id = ? OR p2.user_id = ?
            ORDER BY k.jadwal DESC
        ", [$user_id, $user_id, $user_id, $user_id]);
        
        $activities = $query->getResultArray();
        
        foreach ($activities as &$row) {
            $row['id'] = (int)$row['id'];
            $row['max_slot'] = (int)$row['max_slot'];
            $row['jumlah_peserta'] = (int)$row['jumlah_peserta'];
            $row['host_id'] = (int)$row['user_id'];
            $row['is_host'] = (bool)$row['is_host'];
        }
        
        return $this->respond(["data" => $activities], 200);
    }
    
    public function detail($id = null)
    {
        if (empty($id)) {
            return $this->respond(["message" => "Parameter id diperlukan."], 400);
        }
        
        $db = \Config\Database::connect();
        $id = (int)$id;
        
        $query = $db->query("
            SELECT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.skill_level, k.foto_tempat, k.tanggal_input, k.user_id,
                 u.nama as host_nama,
                 u.foto_profil as host_foto
            FROM kegiatan k
            LEFT JOIN users u ON k.user_id = u.id
            WHERE k.id = ?
        ", [$id]);
        
        $kegiatan = $query->getRowArray();
        
        if ($kegiatan) {
            $p_query = $db->query("SELECT u.id, u.nama, u.foto_profil FROM participants p JOIN users u ON p.user_id = u.id WHERE p.kegiatan_id = ?", [$id]);
            $peserta = $p_query->getResultArray();
            
            $kegiatan['id'] = (int)$kegiatan['id'];
            $kegiatan['max_slot'] = (int)$kegiatan['max_slot'];
            $kegiatan['host_id'] = (int)$kegiatan['user_id'];
            $kegiatan['jumlah_peserta'] = count($peserta);
            $kegiatan['peserta'] = $peserta;
            unset($kegiatan['user_id']);
            
            return $this->respond(["data" => $kegiatan], 200);
        }
        
        return $this->respond(["message" => "Kegiatan tidak ditemukan."], 404);
    }
}
