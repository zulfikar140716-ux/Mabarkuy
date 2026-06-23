<?php
$mysqli = new mysqli("127.0.0.1", "root", "", "mabar_kuy");
if ($mysqli->connect_error) {
    die("Connection failed: " . $mysqli->connect_error);
}

// Convert database to utf8mb4
$q1 = $mysqli->query("ALTER DATABASE mabar_kuy CHARACTER SET = utf8mb4 COLLATE = utf8mb4_unicode_ci;");
if ($q1) {
    echo "Database charset converted successfully.\n";
} else {
    echo "Error converting database: " . $mysqli->error . "\n";
}

// Convert tables to utf8mb4
$tables = ['chat_messages', 'kegiatan', 'users', 'participants'];
foreach ($tables as $table) {
    $q = $mysqli->query("ALTER TABLE $table CONVERT TO CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;");
    if ($q) {
        echo "Table '$table' converted successfully.\n";
    } else {
        echo "Error converting table '$table': " . $mysqli->error . "\n";
    }
}

$mysqli->close();
?>
