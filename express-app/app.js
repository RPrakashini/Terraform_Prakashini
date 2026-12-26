const express = require("express");

const app = express();
const PORT = process.env.PORT || 3000;
const BACKEND_URL =
    process.env.BACKEND_URL || "http://127.0.0.1:5000/api";

app.get("/", async (req, res) => {
    try {
        const response = await fetch(BACKEND_URL);

        if (!response.ok) {
            throw new Error(`Backend returned ${response.status}`);
        }

        const data = await response.json();

        res.send(`
            <h1>Node.js Frontend</h1>
            <h2>Response from Flask Backend</h2>
            <p>${data.message}</p>
            <p>Service: ${data.service}</p>
        `);
    } catch (error) {
        console.error("Backend connection failed:", error.message);
        res.status(500).send("Unable to connect to Flask Backend");
    }
});

app.listen(PORT, "0.0.0.0", () => {
    console.log(`Frontend running on port ${PORT}`);
});
