<?php

namespace App\Controllers;

use CodeIgniter\RESTful\ResourceController;

class Upload extends ResourceController
{
    public function image()
    {
        $file = $this->request->getFile('image');
        
        if (!$file->isValid()) {
            return $this->respond(['message' => 'File tidak valid atau tidak ditemukan.'], 400);
        }

        $newName = $file->getRandomName();
        $file->move(FCPATH . 'uploads', $newName);
        
        $baseUrl = base_url('uploads/' . $newName);
        
        return $this->respondCreated([
            'message' => 'Gambar berhasil diupload.',
            'url' => $baseUrl
        ]);
    }
}
