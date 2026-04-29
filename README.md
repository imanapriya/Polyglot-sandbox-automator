# The Polyglot Sandbox Automator

A containerized, automated code-execution platform designed to safely test and run code snippets in isolated environments (similar to a local Replit or LeetCode backend).

## 📂 Project Structure

```text
/e:/Montu/
├── src/                        # 🧠 The Core Application
│   └── index.ts                 # Main Express API Server. Validates, writes temp files, and spawns docker runners.
├── containers/                 # 🐋 Docker Images Configurations
│   ├── api/                     # Dockerfile for the central TS/Node REST API.
│   ├── python/                  # Dockerfile for the Python executor.
│   └── nodejs/                  # Dockerfile for the Node.js executor.
├── scripts/                    # 🛠️ Automation Helpers
│   └── manage.sh                # Shell scripts for building, testing, cleaning, and monitoring logs.
├── docker-compose.yml          # Orchestrates the API and Redis (Caching/Rate Limiting setup) together.
├── package.json & tsconfig.json# TypeScript settings and API dependencies.
└── temp/                       # 📁 Shared temp folder where user code snippets are written before execution.
```

## ⚙️ How It Works (The Lifecycle)

When you send a chunk of code to the API, exactly 5 things happen:

1. **The Request:** Ensure the system is running, then send a `POST` request with your code and desired language (e.g., `nodejs` or `python`) to `http://localhost:3000/execute`.
2. **Setup:** The Node.js API (running in `src/index.ts`) generates a unique ID (UUID) and creates a temporary file containing your exact code inside the shared `temp/` folder (or named Docker volume).
3. **Execution:** The API leverages its `docker.sock` mapping to command the host Docker Daemon to spin up an **ephemeral** side-container. 
   * It uses the designated executor image (`sandbox-python` or `sandbox-nodejs`).
   * It applies strict bounds (e.g. `256m` memory limit, missing network bridge, non-root user).
   * It mounts your temporary script inside the container to safely run it.
4. **Cleanup:** Once Docker completes the run, it outputs stdout/stderr back to the API. The API then deletes the script file inside `temp/`.
5. **The Response:** The API wraps the execution outcome in JSON and sends it back to you.

## 🚀 What You Can Do Now

### 1. Test it With Postman or PowerShell
Try modifying and sending code payloads. In PowerShell, you can run:

```powershell
Invoke-RestMethod -Uri "http://localhost:3000/execute" -Method Post -ContentType "application/json" -Body '{"language": "nodejs", "code": "const x = 10; console.log(`The number is ${x}`)"}'
```

Or test a syntax error to see how stderr returns gracefully:
```powershell
Invoke-RestMethod -Uri "http://localhost:3000/execute" -Method Post -ContentType "application/json" -Body '{"language": "python", "code": "print(1 / 0)"}'
```

### 2. Add Caching / Rate Limiting (Extend)
The project comes pre-connected to a Redis instance! Inside `src/index.ts`, you have initialized `redis` on line 11. 
You can use it to:
- Block bad actors requesting > 10 times a minute.
- Cache the *exact* hashes of identical code snippets (so if someone executes `print("hello")`, it returns instantly without spinning up Docker again).

### 3. Add New Languages
To add `Go` or `C++`, you just need to:
1. Create a `containers/go/Dockerfile` that builds and compiles code.
2. Build the new container image `docker build -t sandbox-go -f ...` (or add it to `manage.sh`).
3. Add `'go'` to the `['python', 'nodejs']` validation array inside `src/index.ts`.
### Thank You
