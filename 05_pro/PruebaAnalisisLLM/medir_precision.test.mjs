// Pruebas del script de medición de T-101 (#77), sin Gemini: node --test 05_pro/PruebaAnalisisLLM
import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';

import {validateCatalog} from '../../04_imp/servicio_whatsapp/src/catalog.js';
import {leerCsv, leerMuestra, medir} from './medir_precision.mjs';

const catalogo = validateCatalog({
  surtidores: [{nombre: 'Las Vegas', alias: ['vegas']}, {nombre: 'Sointa', alias: []}],
  combustibles: ['Gasolina', 'Diesel', 'Gasolina Premium', 'Diesel ULS'],
  filas: ['SIN_FILA', 'CORTA', 'MEDIA', 'LARGA']
});
const mensajes = [
  {id: 'A1', fecha: '2026-11-20T10:00:00-04:00', texto: 'En Las Vegas hay gasolina', esperados: ['Las Vegas|Gasolina|DISPONIBLE']},
  {id: 'A2', fecha: '2026-11-20T10:01:00-04:00', texto: '¿hay diesel en Sointa?', esperados: []},
  {id: 'A3', fecha: '2026-11-20T10:02:00-04:00', texto: 'Se acabó la gasolina en Sointa', esperados: ['Sointa|Gasolina|AGOTADO']},
  {id: 'A4', fecha: '2026-11-20T10:03:00-04:00', texto: 'gracias', esperados: []}
];

/** Un LLM falso que responde con los avisos dados por número de mensaje del lote. */
const llmFalso = avisos => async ({user}) => {
  const ids = JSON.parse(user).mensajes.map(m => m.id);
  return {avisos: ids.flatMap((id, i) => (avisos[i] ?? []).map(([surtidor, combustible, estado]) =>
    ({mensaje: id, surtidor, combustible, estado, fila: 'NO_MENCIONADA'}))),
    descartados: ids.filter((_, i) => !(avisos[i] ?? []).length).map(id => ({mensaje: id, motivo: 'NO_RELEVANTE'}))};
};

test('con un LLM que acierta todo, la cadena completa da 100 % en avisos y descartes', async () => {
  const {resultado} = await medir({mensajes, catalogo, lote: 3,
    analizar: llmFalso([[['Las Vegas', 'Gasolina', 'DISPONIBLE']], [], [['Sointa', 'Gasolina', 'AGOTADO']], []])});
  // El lote de 3 deja el cuarto mensaje en un segundo lote: los índices vuelven a empezar.
  assert.equal(resultado.cadenaCompleta.precisionAvisos, 100);
  assert.equal(resultado.cadenaCompleta.precisionDescartes, 100);
});

test('un aviso inventado sobre una pregunta lo quita el validador, pero cuenta contra el LLM solo', async () => {
  const {resultado} = await medir({mensajes, catalogo, lote: 10, analizar: llmFalso([
    [['Las Vegas', 'Gasolina', 'DISPONIBLE']], [['Sointa', 'Diesel', 'DISPONIBLE']],
    [['Sointa', 'Gasolina', 'DISPONIBLE']], []])});
  const c = resultado.cadenaCompleta, l = resultado.soloLlm;
  assert.equal(l.precisionDescartes, 50);
  assert.equal(c.precisionDescartes, 100, 'una pregunta nunca confirma un estado (RN-06.9)');
  assert.equal(c.avisosAcertados, 1, 'A3 dice que se acabó: el validador no deja pasar DISPONIBLE');
  assert.equal(c.precisionAvisos, 100, 'lo que llega al backend está bien');
  assert.equal(c.coberturaAvisos, 50, 'pero falta el aviso de A3');
  assert.equal(l.precisionAvisos, 33.3, 'el LLM solo mandaba 3 avisos y 1 estaba bien');
  assert.deepEqual(c.errores.map(e => e.id), ['A3']);
});

test('la muestra del repositorio tiene al menos 100 mensajes, sin números de teléfono, y avisos del catálogo', () => {
  const muestra = leerMuestra(readFileSync(new URL('./muestra/muestra_anotada.csv', import.meta.url), 'utf8'));
  assert.ok(muestra.length >= 100);
  assert.equal(new Set(muestra.map(m => m.id)).size, muestra.length);
  for (const m of muestra) {
    assert.doesNotMatch(m.texto, /\b[67]\d{7}\b|\+591/, m.id);
    assert.match(m.fecha, /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}-04:00$/, m.id);
    for (const a of m.esperados) assert.match(a, /^[^|]+\|(Gasolina|Diesel|Gasolina Premium|Diesel ULS|Desconocido)\|(DISPONIBLE|AGOTADO)$/, m.id);
    assert.ok(m.esperados.length || m.motivo, `${m.id}: o avisos o motivo de descarte`);
  }
});

test('leerCsv entiende comillas, punto y coma y saltos de línea dentro de un campo', () => {
  const filas = leerCsv('﻿id;texto\r\nM1;"uno; dos\ny ""tres"""\r\n');
  assert.deepEqual(filas, [{id: 'M1', texto: 'uno; dos\ny "tres"'}]);
});
