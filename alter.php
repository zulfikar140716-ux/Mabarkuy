<?php
$mysqli = new mysqli("127.0.0.1", "root", "", "mabar_kuy");
if ($mysqli->connect_error) {
    die("Connection failed: " . $mysqli->connect_error);
}

$query = "ALTER TABLE kegiatan ADD COLUMN skill_level VARCHAR(50) DEFAULT 'Intermediate', ADD COLUMN foto_tempat VARCHAR(255) DEFAULT NULL;";
if ($mysqli->query($query) === TRUE) {
    echo "Columns added successfully";
} else {
    echo "Error adding columns: " . $mysqli->error;
}
$mysqli->close();
?>
