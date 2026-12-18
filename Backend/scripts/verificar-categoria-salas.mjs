import assert from "node:assert/strict";
import { randomBytes } from "node:crypto";
import { once } from "node:events";
import { WebSocket } from "ws";

const argumento = process.argv[2];
if (!argumento) throw new Error("Indica la URL del Worker de pruebas.");
const base = new URL(argumento);
assert.ok(base.protocol === "https:" || (base.protocol === "http:" && ["localhost", "127.0.0.1", "[::1]"].includes(base.hostname)),
  "Usa HTTPS o un Worker local.");
assert.ok(!base.username && !base.password && !base.search && !base.hash && base.pathname === "/",
  "Indica solo el origen del Worker.");

const categoria = "4x4";
const rutaSalas = new URL("/v1/rooms", base);
const sockets = new Set();
const credencialJugador = () => randomBytes(32).toString("hex");

async function post(url, body, headers) {
  const respuesta = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(15_000),
  });
  const datos = await respuesta.json();
  assert.ok(respuesta.ok, `POST ${url.pathname}: HTTP ${respuesta.status} (${datos.error ?? "sin código de error"})`);
  assert.equal(datos.version, 1);
  return datos;
}

function conectar(sala, nombre, jugador, hostToken) {
  const url = new URL(sala.href + "/connect");
  url.protocol = base.protocol === "https:" ? "wss:" : "ws:";
  url.searchParams.set("name", nombre);
  url.searchParams.set("presence", "1");
  const headers = { "X-Cuvo-Player-Token": jugador };
  if (hostToken) headers["X-Cuvo-Host-Token"] = hostToken;
  const socket = new WebSocket(url, { headers, handshakeTimeout: 10_000 });
  sockets.add(socket);
  socket.on("error", () => {});
  socket.on("close", () => sockets.delete(socket));

  return {
    socket,
    estado(aceptar = () => true) {
      return new Promise((resolve, reject) => {
        const limpiar = () => {
          clearTimeout(plazo);
          socket.off("message", recibir);
          socket.off("error", fallar);
          socket.off("close", cerrar);
        };
        const fallar = error => {
          limpiar();
          reject(error);
        };
        const cerrar = codigo => fallar(new Error(`${nombre}: WebSocket cerrado (${codigo}).`));
        const recibir = raw => {
          if (raw.toString() === "cuvo-pong") return;
          try {
            const estado = JSON.parse(raw);
            if (estado.type !== "room_state" || !aceptar(estado)) return;
            assert.equal(estado.version, 1);
            limpiar();
            resolve(estado);
          } catch (error) {
            fallar(error);
          }
        };
        const plazo = setTimeout(() => fallar(new Error(`${nombre}: no llegó el estado de sala.`)), 12_000);
        socket.on("message", recibir);
        socket.once("error", fallar);
        socket.once("close", cerrar);
      });
    },
  };
}

function confirmarCategoria(estado, fase) {
  assert.equal(estado.category, categoria, `${fase}: category debe ser ${categoria}`);
  if (estado.round) assert.equal(estado.round.category, categoria, `${fase}: categoría de la ronda`);
}

try {
  const { code, hostToken } = await post(rutaSalas, { category: categoria });
  assert.match(code, /^[A-Z2-9]{6}$/);
  assert.match(hostToken, /^[0-9a-f]{64}$/);
  const sala = new URL(rutaSalas.href + "/" + code);
  const jugador = credencialJugador();
  const anfitrion = conectar(sala, "QA anfitrión", jugador, hostToken);
  const primero = await anfitrion.estado();
  assert.equal(primero.round, null);
  confirmarCategoria(primero, "Primer mensaje del anfitrión");

  const invitados = [credencialJugador(), credencialJugador()];
  const clientes = [anfitrion];
  for (const [indice, invitado] of invitados.entries()) {
    const cliente = conectar(sala, `QA invitado ${indice + 1}`, invitado);
    clientes.push(cliente);
    const estado = await cliente.estado();
    assert.equal(estado.round, null);
    confirmarCategoria(estado, `Primer mensaje del invitado ${indice + 1}`);
  }

  const urlRonda = new URL(sala.href + "/round");
  const titulares = { "X-Cuvo-Host-Token": hostToken, "X-Cuvo-Player-Token": jugador };
  const scramble = "Rw U2 Fw' L2 D' R U Bw2 Rw' F";
  const iniciar = anterior => Promise.all([
    ...clientes.map(cliente => cliente.estado(estado => estado.round && estado.round.id !== anterior)),
    post(urlRonda, { category: categoria, scramble,
      ...(anterior ? { previousRoundId: anterior, force: true } : {}) }, titulares),
  ]);
  const estadosIniciales = await iniciar();
  const { round: primera } = estadosIniciales.pop();
  assert.equal(primera.category, categoria);
  for (const estado of estadosIniciales) {
    confirmarCategoria(estado, "Primera ronda");
    assert.equal(estado.round.id, primera.id);
  }

  const estadosSiguientes = await iniciar(primera.id);
  const { round: segunda } = estadosSiguientes.pop();
  assert.equal(segunda.number, 2);
  assert.equal(segunda.category, categoria);
  for (const estado of estadosSiguientes) {
    confirmarCategoria(estado, "Segunda ronda");
    assert.equal(estado.round.id, segunda.id);
  }

  const desconectado = clientes.at(-1);
  const cerrado = once(desconectado.socket, "close");
  desconectado.socket.close(1000, "leave");
  await cerrado;
  const regreso = await conectar(sala, "QA invitado 2", invitados[1]).estado();
  confirmarCategoria(regreso, "Reconexión");
  assert.equal(regreso.round.id, segunda.id);
  console.log(`${base.origin}: 4x4 desde el primer mensaje para los tres jugadores, tras avanzar y al reconectar.`);
} finally {
  for (const socket of sockets) socket.terminate();
}
