<?php

namespace App\Controllers;

use CodeIgniter\RESTful\ResourceController;

class Kegiatan extends ResourceController
{
    public function create()
    {
        $json = $this->request->getJSON();
        if (!empty($json->user_id) && !empty($json->judul) && !empty($json->deskripsi) && !empty($json->lokasi) && !empty($json->jadwal) && !empty($json->skill_level)) {
            $max_slot = isset($json->max_slot) ? (int)$json->max_slot : 4;
            if ($max_slot < 2) {
                return $this->respond(["message" => "Maksimal peserta minimal harus 2 orang."], 400);
            }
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
                'waktu_selesai' => isset($json->waktu_selesai) ? htmlspecialchars(strip_tags($json->waktu_selesai)) : 'Sampai Selesai',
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
            SELECT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.waktu_selesai, k.tanggal_input, k.user_id,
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
            $now = new \DateTime();
            foreach ($results as $row) {
                // Check if event is past
                $jadwal_str = $row['jadwal'];
                $waktu_selesai = $row['waktu_selesai'] ?? 'Sampai Selesai';
                
                try {
                    $jadwal_dt = new \DateTime($jadwal_str);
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
                        continue; // skip past event
                    }
                } catch (\Exception $e) {
                    // ignore and do not filter
                }

                $p_query = $db->query("SELECT u.id, u.nama, u.foto_profil FROM participants p JOIN users u ON p.user_id = u.id WHERE p.kegiatan_id = ?", [$row['id']]);
                $peserta = $p_query->getResultArray();
                
                $row['id'] = (int)$row['id'];
                $row['max_slot'] = (int)$row['max_slot'];
                $row['jumlah_peserta'] = (int)$row['jumlah_peserta'];
                $row['host_id'] = (int)$row['user_id'];
                $row['host_foto'] = $row['host_foto'] ?? '';
                $row['waktu_selesai'] = $row['waktu_selesai'] ?? 'Sampai Selesai';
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
            SELECT DISTINCT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.waktu_selesai, k.tanggal_input, k.user_id,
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
            $row['waktu_selesai'] = $row['waktu_selesai'] ?? 'Sampai Selesai';
            
            // Hitung apakah kegiatan sudah selesai
            $isFinished = false;
            try {
                $now = new \DateTime('now', new \DateTimeZone('Asia/Jakarta'));
                $jadwal_dt = new \DateTime($row['jadwal'], new \DateTimeZone('Asia/Jakarta'));
                $end_dt = clone $jadwal_dt;
                $wSelesai = $row['waktu_selesai'];
                
                if ($wSelesai === 'Sampai Selesai' || empty($wSelesai)) {
                    $end_dt->modify('+3 hours');
                } else {
                    if (preg_match('/(\d{2}):(\d{2})/', $wSelesai, $matches)) {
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
            $row['is_finished'] = $isFinished;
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
            SELECT k.id, k.judul, k.deskripsi, k.kategori, k.lokasi, k.jadwal, k.max_slot, k.waktu_selesai, k.skill_level, k.foto_tempat, k.tanggal_input, k.user_id,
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
            $kegiatan['waktu_selesai'] = $kegiatan['waktu_selesai'] ?? 'Sampai Selesai';
            $kegiatan['peserta'] = $peserta;
            unset($kegiatan['user_id']);
            
            return $this->respond(["data" => $kegiatan], 200);
        }
        
        return $this->respond(["message" => "Kegiatan tidak ditemukan."], 404);
    }

    public function update($id = null)
    {
        $json = $this->request->getJSON();
        if (empty($json->id) || empty($json->user_id)) {
            return $this->respond(["message" => "Data tidak lengkap. Butuh id dan user_id."], 400);
        }

        $db = \Config\Database::connect();
        $id = (int)$json->id;
        $user_id = (int)$json->user_id;

        $kegiatan = $db->table('kegiatan')->where('id', $id)->get()->getRow();
        if (!$kegiatan) {
            return $this->respond(["message" => "Kegiatan tidak ditemukan."], 404);
        }

        if ((int)$kegiatan->user_id !== $user_id) {
            return $this->respond(["message" => "Anda tidak memiliki hak untuk mengedit kegiatan ini."], 403);
        }

        $updateData = [];
        if (isset($json->judul)) $updateData['judul'] = htmlspecialchars(strip_tags($json->judul));
        if (isset($json->deskripsi)) $updateData['deskripsi'] = htmlspecialchars(strip_tags($json->deskripsi));
        if (isset($json->kategori)) $updateData['kategori'] = htmlspecialchars(strip_tags($json->kategori));
        if (isset($json->lokasi)) $updateData['lokasi'] = htmlspecialchars(strip_tags($json->lokasi));
        if (isset($json->jadwal)) $updateData['jadwal'] = htmlspecialchars(strip_tags($json->jadwal));
        if (isset($json->max_slot)) {
            $max_slot = (int)$json->max_slot;
            if ($max_slot < 2) {
                return $this->respond(["message" => "Maksimal peserta minimal harus 2 orang."], 400);
            }
            $updateData['max_slot'] = $max_slot;
        }
        if (isset($json->skill_level)) $updateData['skill_level'] = htmlspecialchars(strip_tags($json->skill_level));
        if (isset($json->foto_tempat)) $updateData['foto_tempat'] = htmlspecialchars(strip_tags($json->foto_tempat));
        if (isset($json->waktu_selesai)) $updateData['waktu_selesai'] = htmlspecialchars(strip_tags($json->waktu_selesai));

        if (empty($updateData)) {
            return $this->respond(["message" => "Tidak ada data yang diubah."], 400);
        }

        if ($db->table('kegiatan')->where('id', $id)->update($updateData)) {
            return $this->respond(["message" => "Kegiatan berhasil diperbarui."], 200);
        } else {
            return $this->respond(["message" => "Gagal memperbarui kegiatan."], 500);
        }
    }

    public function delete($id = null)
    {
        $json = $this->request->getJSON();
        if (empty($json->id) || empty($json->user_id)) {
            return $this->respond(["message" => "Data tidak lengkap. Butuh id dan user_id."], 400);
        }

        $db = \Config\Database::connect();
        $id = (int)$json->id;
        $user_id = (int)$json->user_id;

        $kegiatan = $db->table('kegiatan')->where('id', $id)->get()->getRow();
        if (!$kegiatan) {
            return $this->respond(["message" => "Kegiatan tidak ditemukan."], 404);
        }

        if ((int)$kegiatan->user_id !== $user_id) {
            return $this->respond(["message" => "Anda tidak memiliki hak untuk menghapus kegiatan ini."], 403);
        }

        if ($db->table('kegiatan')->where('id', $id)->delete()) {
            return $this->respond(["message" => "Kegiatan berhasil dihapus."], 200);
        } else {
            return $this->respond(["message" => "Gagal menghapus kegiatan."], 500);
        }
    }
}
