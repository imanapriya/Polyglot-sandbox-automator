import express from 'express';
import Redis from 'ioredis';
import { v4 as uuidv4 } from 'uuid';
import { exec } from 'child_process';
import { promises as fs } from 'fs';
import path from 'path';

const app = express();
app.use(express.json());
app.use(express.static('public'));

const redis = new Redis(process.env.REDIS_URL || 'redis://localhost:6379');

// This directory is mapped to the volume in docker-compose
const TEMP_DIR = path.join(__dirname, '../temp');

app.post('/execute', async (req, res) => {
    try {
        const { language, code } = req.body;

        if (!['python', 'nodejs'].includes(language)) {
            return res.status(400).json({ error: 'Unsupported language' });
        }
        
        const id = uuidv4();
        const ext = language === 'python' ? 'py' : 'js';
        const filename = `${id}.${ext}`;
        const filepath = path.join(TEMP_DIR, filename);

        // Ensure temp dir exists
        await fs.mkdir(TEMP_DIR, { recursive: true }).catch(() => {});

        // Write code to temp file mapping
        await fs.writeFile(filepath, code);

        const dockerImage = `sandbox-${language}:latest`;
        const volumeName = process.env.TEMP_VOLUME_NAME || 'polyglot_sandbox_temp';
        
        // Security best practices: memory limit, cpu limit, no network, non-root user
        const dockerCmd = `docker run --rm --memory=256m --cpus=0.5 --network none -v ${volumeName}:/app/code ${dockerImage} /app/code/${filename}`;

        exec(dockerCmd, async (error, stdout, stderr) => {
            // Clean up temp file
            await fs.unlink(filepath).catch(console.error);

            if (error) {
                return res.status(200).json({ status: 'error', output: stderr || error.message });
            }

            return res.status(200).json({ status: 'success', output: stdout });
        });

    } catch (err) {
        console.error(err);
        res.status(500).json({ error: 'Internal server error' });
    }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`API running on port ${PORT}`);
});
