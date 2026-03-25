# python-app/app.py
from flask import Flask, request, render_template_string, jsonify, session
import subprocess
import os
import sqlite3
import pickle
import base64
import redis
import mysql.connector
from datetime import datetime

app = Flask(__name__)
app.secret_key = os.environ.get('SECRET_KEY', 'vulnerable_secret_key')

# Redis connection
redis_client = redis.Redis(
    host=os.environ.get('REDIS_HOST', 'redis'),
    port=int(os.environ.get('REDIS_PORT', 6379)),
    decode_responses=True
)

# MySQL connection
def get_db():
    return mysql.connector.connect(
        host=os.environ.get('DB_HOST', 'mysql'),
        user=os.environ.get('DB_USER', 'vuln_user'),
        password=os.environ.get('DB_PASSWORD', 'vuln_pass'),
        database=os.environ.get('DB_NAME', 'vulnerable_db')
    )

# Health check
@app.route('/health')
def health():
    return {'status': 'healthy', 'timestamp': datetime.now().isoformat()}

# 1. SSTI with Jinja2
@app.route('/ssti/jinja2')
def ssti_jinja2():
    template = request.args.get('template', '<h1>Hello {{ name }}</h1>')
    name = request.args.get('name', 'Guest')
    
    try:
        rendered = render_template_string(template, name=name)
        return render_template_string(HTML_TEMPLATE.format(
            content=f'''
            <h2>🔓 Jinja2 SSTI</h2>
            <form method="GET">
                <textarea name="template" rows="3" style="width:100%">{escape_html(template)}</textarea>
                <input type="text" name="name" value="{escape_html(name)}">
                <button type="submit">Render</button>
            </form>
            <h3>Output:</h3>
            <div>{rendered}</div>
            <details>
                <summary>💡 Exploit</summary>
                <pre>{{{{ config }}}}
{{{{ self.__init__.__globals__.__builtins__.__import__('os').popen('whoami').read() }}}}</pre>
            </details>
            '''
        ))
    except Exception as e:
        return f'Error: {str(e)}'

# 2. Command Injection
@app.route('/cmd/injection')
def cmd_injection():
    host = request.args.get('host', 'localhost')
    
    try:
        result = subprocess.run(f'ping -c 4 {host}', shell=True, capture_output=True, text=True, timeout=5)
        output = result.stdout or result.stderr
    except Exception as e:
        output = str(e)
    
    return render_template_string(HTML_TEMPLATE.format(content=f'''
        <h2>🔓 Command Injection</h2>
        <form method="GET">
            <input type="text" name="host" value="{escape_html(host)}">
            <button type="submit">Ping</button>
        </form>
        <h3>Output:</h3>
        <pre>{escape_html(output)}</pre>
        <details>
            <summary>💡 Exploit</summary>
            <pre>127.0.0.1; whoami</pre>
        </details>
    '''))

# 3. Code Execution
@app.route('/api/execute', methods=['POST'])
def api_execute():
    code = request.json.get('code', '')
    
    try:
        result = eval(code)
        return jsonify({'success': True, 'result': str(result)})
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)})

# 4. SQL Injection
@app.route('/sql/search')
def sql_search():
    username = request.args.get('username', '')
    db = get_db()
    cursor = db.cursor(dictionary=True)
    
    # VULNERABLE: Direct concatenation
    query = f"SELECT * FROM users WHERE username = '{username}'"
    
    try:
        cursor.execute(query)
        rows = cursor.fetchall()
        cursor.close()
        db.close()
        
        return render_template_string(HTML_TEMPLATE.format(content=f'''
            <h2>🔓 SQL Injection</h2>
            <form method="GET">
                <input type="text" name="username" value="{escape_html(username)}">
                <button type="submit">Search</button>
            </form>
            <h3>Query:</h3>
            <code>{escape_html(query)}</code>
            <h3>Results:</h3>
            <pre>{escape_html(str(rows))}</pre>
            <details>
                <summary>💡 Exploit</summary>
                <pre>' OR '1'='1</pre>
            </details>
        '''))
    except Exception as e:
        return f'Error: {str(e)}'

# 5. Path Traversal
@app.route('/file/read')
def file_read():
    filename = request.args.get('file', 'welcome.txt')
    
    # VULNERABLE: Path traversal
    base_path = os.path.join(os.path.dirname(__file__), 'public', 'files')
    file_path = os.path.join(base_path, filename)
    
    try:
        with open(file_path, 'r') as f:
            content = f.read()
        
        return render_template_string(HTML_TEMPLATE.format(content=f'''
            <h2>🔓 Path Traversal</h2>
            <form method="GET">
                <input type="text" name="file" value="{escape_html(filename)}">
                <button type="submit">Read</button>
            </form>
            <h3>Content:</h3>
            <pre>{escape_html(content)}</pre>
            <details>
                <summary>💡 Exploit</summary>
                <pre>../../../etc/passwd</pre>
            </details>
        '''))
    except Exception as e:
        return f'Error: {str(e)}'

# 6. XSS
@app.route('/xss/comment')
def xss_comment():
    comment = request.args.get('comment', '')
    
    return render_template_string(HTML_TEMPLATE.format(content=f'''
        <h2>🔓 XSS Vulnerability</h2>
        <form method="GET">
            <textarea name="comment" rows="4" cols="50"></textarea>
            <br>
            <button type="submit">Post</button>
        </form>
        <h3>Comment:</h3>
        <div>{comment}</div>
        <details>
            <summary>💡 Exploit</summary>
            <pre>&lt;script&gt;alert('XSS')&lt;/script&gt;</pre>
        </details>
    '''))

# Helper functions
def escape_html(text):
    if not text:
        return ''
    return str(text).replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;').replace('"', '&quot;').replace("'", '&#39;')

HTML_TEMPLATE = '''
<!DOCTYPE html>
<html>
<head>
    <title>Vulnerable Python App</title>
    <style>
        body { font-family: monospace; margin: 20px; background: #1e1e1e; color: #d4d4d4; }
        .container { max-width: 1200px; margin: auto; background: #2d2d2d; padding: 20px; border-radius: 5px; }
        input, textarea { background: #3c3c3c; color: #d4d4d4; border: 1px solid #555; padding: 5px; width: 100%; margin: 5px 0; }
        button { background: #0e639c; color: white; border: none; padding: 5px 10px; cursor: pointer; }
        pre { background: #1e1e1e; padding: 10px; overflow-x: auto; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🔓 Vulnerable Python Application (Docker)</h1>
        {content}
        <hr>
        <a href="/">Home</a>
    </div>
</body>
</html>
'''

if __name__ == '__main__':
    # Create files directory
    os.makedirs(os.path.join(os.path.dirname(__file__), 'public', 'files'), exist_ok=True)
    with open(os.path.join(os.path.dirname(__file__), 'public', 'files', 'welcome.txt'), 'w') as f:
        f.write('Welcome to the vulnerable app!')
    
    app.run(host='0.0.0.0', port=5000)