<?php
$host = 'localhost';
$user = 'phat';
$pass = 'phat';
$db = 'XYZ_Company_Project';

$conn = new mysqli($host, $user, $pass, $db);
if ($conn->connect_error) {
    die("Connection failed: " . $conn->connect_error);
}

$personID = $_POST['personID'];
$lastname = $_POST['lastname'];
$firstname = $_POST['firstname'];
$age = $_POST['age'];
$gender = $_POST['gender'];
$address1 = $_POST['addressline1'];
$address2 = $_POST['addressline2'];
$city = $_POST['city'];
$state = $_POST['state'];
$zipcode = $_POST['zipcode'];

$sql = "UPDATE PEOPLE SET
        lastname = '$lastname',
        firstname = '$firstname',
        age = $age,
        gender = '$gender',
        addressline1 = '$address1',
        addressline2 = '$address2',
        city = '$city',
        state = '$state',
        zipcode = '$zipcode'
        WHERE personID = $personID";

echo "<p><strong>Executed SQL:</strong> $sql</p>";

if ($conn->query($sql) === TRUE) {
    echo " Update successful.";
} else {
    echo " Error: " . $conn->error;
}

$conn->close();
?>
