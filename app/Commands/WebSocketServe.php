<?php

namespace App\Commands;

use CodeIgniter\CLI\BaseCommand;
use CodeIgniter\CLI\CLI;
use Ratchet\Server\IoServer;
use Ratchet\Http\HttpServer;
use Ratchet\WebSocket\WsServer;
use App\Libraries\ChatServer;

class WebSocketServe extends BaseCommand
{
    protected $group       = 'Sockets';
    protected $name        = 'websocket:serve';
    protected $description = 'Menjalankan WebSocket Server untuk Real-time Chat';

    public function run(array $params)
    {
        $port = 8081; // Port untuk websocket
        
        CLI::write("Menjalankan WebSocket Server di port $port...", 'green');

        $server = IoServer::factory(
            new HttpServer(
                new WsServer(
                    new ChatServer()
                )
            ),
            $port,
            '0.0.0.0'
        );

        $server->run();
    }
}
