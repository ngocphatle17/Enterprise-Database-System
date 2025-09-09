<?php
$lastname = $_GET['lastname'];
$firstname = $_GET['firstname'];
$age = $_GET['age'];
$gender = $_GET['gender'];
$address1 = $_GET['address1'];
$address2 = $_GET['address2'];
$city = $_GET['city'];
$state = $_GET['state'];
$zipcode = $_GET['zipcode'];


$conn = new mysqli("localhost", "simon", "simon", "simon");
if ($conn->connect_error) {
    die("Connection failed: " . $conn->connect_error);
}

$sql = "SELECT * 
        FROM PEOPLE 
        WHERE firstname = '$firstname' AND lastname = '$lastname'";
$result = $conn->query($sql);

if ($result) {
    while ($row = $result->fetch_assoc()) {
        printf("Name: %s %s -- Age: %d -- Gender: %s -- Address: %s %s, %s, %s %s -- Status: %s\n",
            $row["firstname"],
            $row["lastname"],
            $row["age"],
            $row["gender"],
            $row["addressline1"],
            $row["addressline2"],
            $row["city"],
            $row["state"],
            $row["zipcode"],
            $row["status"]
        );
    }
    $result->free();
}
$conn->close();
?>
  
