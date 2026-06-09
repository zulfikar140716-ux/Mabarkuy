<?php

namespace App\Controllers;

use CodeIgniter\RESTful\ResourceController;

class Auth extends ResourceController
{
    public function login()
    {
        $json = $this->request->getJSON();
        if (!empty($json->email) && !empty($json->password)) {
            $db = \Config\Database::connect();
            $user = $db->table('users')->where('email', $json->email)->get()->getRow();
            
            if ($user) {
                if (password_verify($json->password, $user->password)) {
                    $totalHosted = $db->table('kegiatan')->where('user_id', $user->id)->countAllResults();
                    $totalJoined = $db->table('participants')->where('user_id', $user->id)->countAllResults();
                    
                    return $this->respond([
                        "message" => "Login berhasil.",
                        "user" => [
                            "id" => (int)$user->id,
                            "nama" => $user->nama,
                            "email" => $user->email,
                            "foto_profil" => $user->foto_profil ?? '',
                            "favorite_sports" => $user->favorite_sports,
                            "lokasi" => $user->lokasi,
                            "total_matches" => (int)$totalHosted + (int)$totalJoined,
                            "total_hosted" => (int)$totalHosted
                        ]
                    ], 200);
                } else {
                    return $this->respond(["message" => "Password salah."], 401);
                }
            } else {
                return $this->respond(["message" => "Email tidak terdaftar."], 404);
            }
        }
        return $this->respond(["message" => "Data tidak lengkap. Butuh: email, password."], 400);
    }

    public function register()
    {
        $json = $this->request->getJSON();
        if (!empty($json->nama) && !empty($json->email) && !empty($json->password)) {
            $db = \Config\Database::connect();
            $exists = $db->table('users')->where('email', $json->email)->countAllResults();
            if ($exists > 0) {
                return $this->respond(["message" => "Email sudah terdaftar."], 400);
            }
            
            $data = [
                'nama' => htmlspecialchars(strip_tags($json->nama)),
                'email' => htmlspecialchars(strip_tags($json->email)),
                'password' => password_hash($json->password, PASSWORD_BCRYPT),
                'favorite_sports' => isset($json->favorite_sports) ? htmlspecialchars(strip_tags($json->favorite_sports)) : '',
                'lokasi' => isset($json->lokasi) ? htmlspecialchars(strip_tags($json->lokasi)) : ''
            ];
            
            if ($db->table('users')->insert($data)) {
                $data['id'] = $db->insertID();
                unset($data['password']);
                return $this->respondCreated([
                    "message" => "User berhasil didaftarkan.",
                    "user" => $data
                ]);
            } else {
                return $this->respond(["message" => "Gagal mendaftarkan user."], 503);
            }
        }
        return $this->respond(["message" => "Data tidak lengkap. Butuh: nama, email, password."], 400);
    }
    
    public function profile($id = null)
    {
        $db = \Config\Database::connect();
        $user = $db->table('users')->where('id', $id)->get()->getRowArray();
        if ($user) {
            unset($user['password']);
            return $this->respond(["user" => $user], 200);
        }
        return $this->respond(["message" => "User tidak ditemukan."], 404);
    }

    public function update_profile()
    {
        $json = $this->request->getJSON();
        if (empty($json->id)) {
            return $this->respond(["message" => "ID user diperlukan."], 400);
        }

        $db = \Config\Database::connect();
        $user = $db->table('users')->where('id', $json->id)->get()->getRowArray();
        
        if (!$user) {
            return $this->respond(["message" => "User tidak ditemukan."], 404);
        }

        $updateData = [];
        if (isset($json->nama)) $updateData['nama'] = htmlspecialchars(strip_tags($json->nama));
        if (isset($json->favorite_sports)) $updateData['favorite_sports'] = htmlspecialchars(strip_tags($json->favorite_sports));
        if (isset($json->lokasi)) $updateData['lokasi'] = htmlspecialchars(strip_tags($json->lokasi));
        if (isset($json->foto_profil)) $updateData['foto_profil'] = $json->foto_profil;

        if (empty($updateData)) {
            return $this->respond(["message" => "Tidak ada data yang diupdate."], 400);
        }

        if ($db->table('users')->where('id', $json->id)->update($updateData)) {
            $updatedUser = $db->table('users')->where('id', $json->id)->get()->getRowArray();
            unset($updatedUser['password']);
            return $this->respond([
                "message" => "Profil berhasil diperbarui.",
                "user" => $updatedUser
            ], 200);
        } else {
            return $this->respond(["message" => "Gagal memperbarui profil."], 500);
        }
    }
}
