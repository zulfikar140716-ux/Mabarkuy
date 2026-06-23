<?php

use CodeIgniter\Router\RouteCollection;

/**
 * @var RouteCollection $routes
 */
$routes->get('/', 'Home::index');

// API Routes
$routes->group('api', function($routes) {
    // Auth Routes
    $routes->post('auth/login', 'Auth::login');
    $routes->post('auth/register', 'Auth::register');
    $routes->get('auth/profile/(:num)', 'Auth::profile/$1');
    $routes->post('auth/update_profile', 'Auth::update_profile');

    // Kegiatan Routes
    $routes->post('kegiatan/create', 'Kegiatan::create');
    $routes->post('kegiatan/join', 'Kegiatan::join');
    $routes->get('kegiatan/read', 'Kegiatan::read');
    $routes->get('kegiatan/detail/(:num)', 'Kegiatan::detail/$1');
    $routes->get('kegiatan/my_activities/(:num)', 'Kegiatan::my_activities/$1');
    $routes->post('kegiatan/update', 'Kegiatan::update');
    $routes->post('kegiatan/delete', 'Kegiatan::delete');

    $routes->post('upload/image', 'Upload::image');

    // Chat Routes
    $routes->get('chat/read/(:num)', 'Chat::read/$1');
    $routes->post('chat/send', 'Chat::send');
});
