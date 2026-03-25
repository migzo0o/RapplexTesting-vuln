// node-app/app.js
const express = require('express');
const session = require('express-session');
const RedisStore = require('connect-redis')(session);
const { createClient } = require('redis');
const mysql = require('mysql2/promise');
const { exec } = require('child_process');
const vm = require('vm');
const path = require('path');
const fs = require('fs').promises;
const ejs = require('ejs');

const app = express();
const port = process.env.PORT || 3000;

// Middleware
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(express.static('public'));

// Redis client
const redisClient = createClient({
    socket: {
        host: process.env.REDIS_HOST || 'redis',
        port: process.env.REDIS_PORT || 6379
    }
});
redisClient.connect().catch(console.error);

// Session configuration
app.use(session({
    store: new RedisStore({ client: redisClient }),
    secret: process.env.SESSION_SECRET || 'vulnerable_secret',
    resave: false,
    saveUninitialized: true,
    cookie: {
        secure: false,
        httpOnly: false, // VULNERABLE: Not HTTP-only
        maxAge: 1000 * 60 * 60 * 24 // 24 hours
    }
}));

// MySQL connection pool
const pool = mysql.createPool({
    host: process.env.DB_HOST || 'mysql',
    user: process.env.DB_USER || 'vuln_user',
    password: process.env.DB_PASSWORD || 'vuln_pass',
    database: process.env.DB_NAME || 'vulnerable_db',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

// Health check endpoint
app.get('/health', (req, res) => {
    res.json({ status: 'healthy', timestamp: new Date().toISOString() });
});

// ============= VULNERABLE ENDPOINTS =============

// 1. SSTI with EJS
app.get('/ssti/ejs', async (req, res) => {
    const template = req.query.template || '<h1>Hello <%= name %></h1>';
    const name = req.query.name || 'Guest';
    
    try {
        const rendered = ejs.render(template, { name: name });
        res.send(renderHTML(`
            <h2>🔓 EJS Template SSTI</h2>
            <form method="GET">
                <textarea name="template" rows="3" style="width:100%">${escapeHtml(template)}</textarea>
                <input type="text" name="name" value="${escapeHtml(name)}">
                <button type="submit">Render</button>
            </form>
            <h3>Output:</h3>
            <div>${rendered}</div>
            <details>
                <summary>💡 Exploit</summary>
                <pre><%= global.process.mainModule.require('child_process').execSync('whoami') %></pre>
            </details>
        `));
    } catch (error) {
        res.send(`Error: ${error.message}`);
    }
});

// 2. Command Injection
app.get('/cmd/injection', (req, res) => {
    const host = req.query.host || 'localhost';
    
    exec(`ping -c 4 ${host}`, (error, stdout, stderr) => {
        const output = stdout || stderr || error?.message || 'Command executed';
        
        res.send(renderHTML(`
            <h2>🔓 Command Injection</h2>
            <form method="GET">
                <input type="text" name="host" value="${escapeHtml(host)}">
                <button type="submit">Ping</button>
            </form>
            <h3>Output:</h3>
            <pre>${escapeHtml(output)}</pre>
            <details>
                <summary>💡 Exploit</summary>
                <pre>127.0.0.1; whoami</pre>
            </details>
        `));
    });
});

// 3. Code Execution
app.post('/api/execute', (req, res) => {
    const code = req.body.code || '';
    
    try {
        const result = eval(code);
        res.json({ success: true, result });
    } catch (error) {
        res.json({ success: false, error: error.message });
    }
});

// 4. SQL Injection
app.get('/sql/search', async (req, res) => {
    const username = req.query.username || '';
    
    // VULNERABLE: Direct concatenation
    const query = `SELECT * FROM users WHERE username = '${username}'`;
    
    try {
        const [rows] = await pool.execute(query);
        res.send(renderHTML(`
            <h2>🔓 SQL Injection</h2>
            <form method="GET">
                <input type="text" name="username" value="${escapeHtml(username)}">
                <button type="submit">Search</button>
            </form>
            <h3>Query:</h3>
            <code>${escapeHtml(query)}</code>
            <h3>Results:</h3>
            <pre>${escapeHtml(JSON.stringify(rows, null, 2))}</pre>
            <details>
                <summary>💡 Exploit</summary>
                <pre>' OR '1'='1</pre>
            </details>
        `));
    } catch (error) {
        res.send(`Error: ${error.message}`);
    }
});

// 5. Path Traversal
app.get('/file/read', async (req, res) => {
    const filename = req.query.file || 'welcome.txt';
    const basePath = path.join(__dirname, 'public', 'files');
    const filePath = path.join(basePath, filename);
    
    try {
        const content = await fs.readFile(filePath, 'utf8');
        res.send(renderHTML(`
            <h2>🔓 Path Traversal</h2>
            <form method="GET">
                <input type="text" name="file" value="${escapeHtml(filename)}">
                <button type="submit">Read</button>
            </form>
            <h3>Content:</h3>
            <pre>${escapeHtml(content)}</pre>
            <details>
                <summary>💡 Exploit</summary>
                <pre>../../../etc/passwd</pre>
            </details>
        `));
    } catch (error) {
        res.send(`Error: ${error.message}`);
    }
});

// 6. XSS
app.get('/xss/comment', (req, res) => {
    const comment = req.query.comment || '';
    
    res.send(renderHTML(`
        <h2>🔓 XSS Vulnerability</h2>
        <form method="GET">
            <textarea name="comment" rows="4" cols="50"></textarea>
            <br>
            <button type="submit">Post</button>
        </form>
        <h3>Comment:</h3>
        <div>${comment}</div>
        <details>
            <summary>💡 Exploit</summary>
            <pre>&lt;script&gt;alert('XSS')&lt;/script&gt;</pre>
        </details>
    `));
});

// Helper function
function escapeHtml(str) {
    if (!str) return '';
    return String(str)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
}

function renderHTML(content) {
    return `
    <!DOCTYPE html>
    <html>
    <head>
        <title>Vulnerable Node.js App</title>
        <style>
            body { font-family: monospace; margin: 20px; background: #1e1e1e; color: #d4d4d4; }
            .container { max-width: 1200px; margin: auto; background: #2d2d2d; padding: 20px; border-radius: 5px; }
            input, textarea { background: #3c3c3c; color: #d4d4d4; border: 1px solid #555; padding: 5px; }
            button { background: #0e639c; color: white; border: none; padding: 5px 10px; cursor: pointer; }
            pre { background: #1e1e1e; padding: 10px; overflow-x: auto; }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>🔓 Vulnerable Node.js Application (Docker)</h1>
            ${content}
            <hr>
            <a href="/">Home</a>
        </div>
    </body>
    </html>
    `;
}

// Start server
app.listen(port, () => {
    console.log(`Node.js app listening on port ${port}`);
});

// Create files directory
fs.mkdir(path.join(__dirname, 'public', 'files'), { recursive: true }).catch(console.error);
fs.writeFile(path.join(__dirname, 'public', 'files', 'welcome.txt'), 'Welcome to the vulnerable app!').catch(console.error);