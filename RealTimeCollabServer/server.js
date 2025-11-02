// --- server.js ---
const WebSocket = require("ws");
const wss = new WebSocket.Server({ port: 8080 });

let clients = new Set();

wss.on("connection", (ws) => {
  console.log("Client connected");
  clients.add(ws);

  ws.on("message", (message) => {
    // broadcast to all other clients
    console.log("Received message:", message.toString());
    for (let client of clients) {
      if (client !== ws && client.readyState === WebSocket.OPEN) {
        client.send(message);
      }
    }
  });

  ws.on("close", () => {
    clients.delete(ws);
    console.log("Client disconnected");
  });
});

console.log("WebSocket server running on ws://localhost:8080");