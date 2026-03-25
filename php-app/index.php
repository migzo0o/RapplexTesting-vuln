<?php
// php-app/index.php
session_start();

// Database connection
function getDB() {
    $host = getenv('DB_HOST') ?: 'mysql';
    $user = getenv('DB_USER') ?: 'vuln_user';
    $pass = getenv('DB_PASSWORD') ?: 'vuln_pass';
    $db = getenv('DB_NAME') ?: 'vulnerable_db';
    
    $conn = new mysqli($host, $user, $pass, $db);
    if ($conn->connect_error) {
        die("Connection failed: " . $conn->connect_error);
    }
    return $conn;
}

// Helper function
function escapeHtml($str) {
    return htmlspecialchars($str, ENT_QUOTES, 'UTF-8');
}

function renderPage($content) {
    return <<<HTML
<!DOCTYPE html>
<html>
<head>
    <title>Vulnerable PHP App</title>
    <style>
        body { font-family: monospace; margin: 20px; background: #1e1e1e; color: #d4d4d4; }
        .container { max-width: 1200px; margin: auto; background: #2d2d2d; padding: 20px; border-radius: 5px; }
        input, textarea { background: #3c3c3c; color: #d4d4d4; border: 1px solid #555; padding: 5px; width: 100%%; margin: 5px 0; }
        button { background: #0e639c; color: white; border: none; padding: 5px 10px; cursor: pointer; }
        pre { background: #1e1e1e; padding: 10px; overflow-x: auto; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🔓 Vulnerable PHP Application (Docker)</h1>
        $content
        <hr>
        <a href="/">Home</a>
    </div>
</body>
</html>
HTML;
}

// Routing
$path = $_SERVER['REQUEST_URI'];
$method = $_SERVER['REQUEST_METHOD'];

// Home page
if ($path === '/' || $path === '/index.php') {
    $content = <<<HTML
<h2>Available Vulnerabilities</h2>
<ul>
    <li><a href="/ssti">SSTI (PHP Template)</a></li>
    <li><a href="/cmd/injection">Command Injection</a></li>
    <li><a href="/code/execution">Code Execution</a></li>
    <li><a href="/sql/search">SQL Injection</a></li>
    <li><a href="/file/read">Path Traversal</a></li>
    <li><a href="/xss/comment">XSS</a></li>
</ul>
HTML;
    echo renderPage($content);
    exit;
}

// 1. SSTI (PHP-based)
if (strpos($path, '/ssti') === 0) {
    $template = $_GET['template'] ?? '<h1>Hello <?php echo $name; ?></h1>';
    $name = $_GET['name'] ?? 'Guest';
    
    // VULNERABLE: eval with user input
    ob_start();
    eval('?>' . $template);
    $output = ob_get_clean();
    
    $content = <<<HTML
<h2>🔓 PHP SSTI (Template Injection)</h2>
<form method="GET">
    <textarea name="template" rows="5" cols="50">$template</textarea>
    <br>
    <input type="text" name="name" value="$name">
    <button type="submit">Render</button>
</form>
<h3>Output:</h3>
<div>$output</div>
<details>
    <summary>💡 Exploit</summary>
    <pre>&lt;?php system('whoami'); ?&gt;</pre>
</details>
HTML;
    echo renderPage($content);
    exit;
}

// 2. Command Injection
if (strpos($path, '/cmd/injection') === 0) {
    $host = $_GET['host'] ?? 'localhost';
    
    // VULNERABLE: Direct command execution
    $output = shell_exec("ping -c 4 $host 2>&1");
    
    $content = <<<HTML
<h2>🔓 Command Injection</h2>
<form method="GET">
    <input type="text" name="host" value="$host">
    <button type="submit">Ping</button>
</form>
<h3>Output:</h3>
<pre>$output</pre>
<details>
    <summary>💡 Exploit</summary>
    <pre>127.0.0.1; whoami</pre>
</details>
HTML;
    echo renderPage($content);
    exit;
}

// 3. Code Execution
if (strpos($path, '/code/execution') === 0) {
    if ($method === 'POST') {
        $code = $_POST['code'] ?? '';
        
        // VULNERABLE: eval with user input
        try {
            eval($code);
            $result = "Code executed successfully";
        } catch (Throwable $e) {
            $result = "Error: " . $e->getMessage();
        }
        
        $content = <<<HTML
<h2>🔓 Code Execution</h2>
<form method="POST">
    <textarea name="code" rows="5" cols="50">$code</textarea>
    <br>
    <button type="submit">Execute</button>
</form>
<h3>Result:</h3>
<pre>$result</pre>
HTML;
        echo renderPage($content);
        exit;
    }
    
    $content = <<<HTML
<h2>🔓 Code Execution</h2>
<form method="POST">
    <textarea name="code" rows="5" cols="50"></textarea>
    <br>
    <button type="submit">Execute</button>
</form>
<details>
    <summary>💡 Exploit</summary>
    <pre>&lt;?php system('whoami'); ?&gt;</pre>
</details>
HTML;
    echo renderPage($content);
    exit;
}

// 4. SQL Injection
if (strpos($path, '/sql/search') === 0) {
    $username = $_GET['username'] ?? '';
    $conn = getDB();
    
    // VULNERABLE: Direct concatenation
    $query = "SELECT * FROM users WHERE username = '$username'";
    $result = $conn->query($query);
    
    $output = "";
    if ($result && $result->num_rows > 0) {
        while($row = $result->fetch_assoc()) {
            $output .= print_r($row, true) . "\n";
        }
    } else {
        $output = "No results or error: " . $conn->error;
    }
    $conn->close();
    
    $content = <<<HTML
<h2>🔓 SQL Injection</h2>
<form method="GET">
    <input type="text" name="username" value="$username">
    <button type="submit">Search</button>
</form>
<h3>Query:</h3>
<code>$query</code>
<h3>Results:</h3>
<pre>$output</pre>
<details>
    <summary>💡 Exploit</summary>
    <pre>' OR '1'='1</pre>
</details>
HTML;
    echo renderPage($content);
    exit;
}

// 5. Path Traversal
if (strpos($path, '/file/read') === 0) {
    $filename = $_GET['file'] ?? 'welcome.txt';
    $basePath = __DIR__ . '/public/files/';
    $filePath = $basePath . $filename;
    
    // VULNERABLE: Direct file inclusion
    $content = "";
    if (file_exists($filePath)) {
        $content = file_get_contents($filePath);
    } else {
        $content = "File not found or error";
    }
    
    $contentHtml = <<<HTML
<h2>🔓 Path Traversal</h2>
<form method="GET">
    <input type="text" name="file" value="$filename">
    <button type="submit">Read</button>
</form>
<h3>Content:</h3>
<pre>$content</pre>
<details>
    <summary>💡 Exploit</summary>
    <pre>../../../etc/passwd</pre>
</details>
HTML;
    echo renderPage($contentHtml);
    exit;
}

// 6. XSS
if (strpos($path, '/xss/comment') === 0) {
    $comment = $_GET['comment'] ?? '';
    
    $content = <<<HTML
<h2>🔓 XSS Vulnerability</h2>
<form method="GET">
    <textarea name="comment" rows="4" cols="50"></textarea>
    <br>
    <button type="submit">Post</button>
</form>
<h3>Comment:</h3>
<div>$comment</div>
<details>
    <summary>💡 Exploit</summary>
    <pre>&lt;script&gt;alert('XSS')&lt;/script&gt;</pre>
</details>
HTML;
    echo renderPage($content);
    exit;
}

// 404
http_response_code(404);
echo renderPage("<h2>404 - Page not found</h2>");
?>