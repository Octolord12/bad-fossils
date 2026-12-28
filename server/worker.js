// The online relay. Each room code is one Durable Object that passes messages between two players.
import { DurableObject } from "cloudflare:workers";

// Sends each request for /room/1234 to the object looking after that room.
export default {
  fetch(request, env) {
    const room = new URL(request.url).pathname.match(/^\/room\/(\d{4})$/);
    if (!room) return new Response("Bad Dinos relay");
    if (request.headers.get("Upgrade") !== "websocket") return new Response("Expected a WebSocket", { status: 426 });
    return env.ROOMS.get(env.ROOMS.idFromName(room[1])).fetch(request);
  },
};

export class Room extends DurableObject {
  // Everyone currently connected to this room.
  players() {
    return this.ctx.getWebSockets().filter((ws) => ws.readyState === 1);
  }

  // A player is arriving, to create or to join.
  fetch(request) {
    const create = new URL(request.url).searchParams.has("create");
    const there = this.players().length;
    const [client, server] = Object.values(new WebSocketPair());
    // Turn them away if the code is taken, the room is missing, or it is full.
    const refuse = create ? (there > 0 && "taken") : (there === 0 ? "nobody" : there > 1 && "full");
    if (refuse) {
      server.accept();
      server.send(JSON.stringify({ t: refuse }));
      server.close(1000, refuse);
    } else {
      this.ctx.acceptWebSocket(server);
      if (!create) {
        // Both are here. They get the same seed so rocks and meteors match.
        const seed = crypto.getRandomValues(new Uint32Array(1))[0];
        for (const ws of this.players()) ws.send(JSON.stringify({ t: "start", seed }));
      }
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  // Pass each message on to the other player.
  webSocketMessage(from, message) {
    if (typeof message !== "string" || message.length > 2000) return from.close(1009, "too big");
    for (const ws of this.players()) if (ws !== from) ws.send(message);
  }

  // Closing or losing the connection counts as leaving.
  webSocketClose(from) {
    this.leave(from);
  }

  webSocketError(from) {
    this.leave(from);
  }

  // Either player leaving ends the room.
  leave(from) {
    for (const ws of this.players()) {
      if (ws === from) continue;
      ws.send(JSON.stringify({ t: "left" }));
      ws.close(1000, "left");
    }
    try { from.close(1000, "bye"); } catch {}
  }
}
