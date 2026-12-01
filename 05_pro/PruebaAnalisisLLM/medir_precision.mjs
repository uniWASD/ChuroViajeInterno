/**
 * T-101 (#77), CP-127: mide qué tan bien interpreta el servicio de WhatsApp/LLM los mensajes de la muestra anotada.
 *
 * Usa exactamente lo que usa el servicio: el mismo prompt (llm-prompt.js), el mismo cliente de Gemini y el mismo
 * validador (analysis.js). Así se mide la cadena completa y, aparte, lo que propuso el LLM antes del validador.
 *
 *   LLM_API_KEY=... node medir_precision.mjs --backend http://127.0.0.1:8080        (catálogo del backend, SERVICE_TOKEN)
 *   LLM_API_KEY=... node medir_precision.mjs --catalogo catalogo.json
 *
 * Opciones: --muestra (por omisión muestra/muestra_anotada.csv), --lote 20, --salida resultados,
 * --minimo-avisos 85, --minimo-descartes 90. El modelo sale de LLM_MODEL (por omisión, el del servicio).
 *
 * El reporte (JSON y Markdown) no trae el texto de ningún mensaje: solo identificadores, surtidores, combustibles y
 * estados. Nunca imprime la clave ni la credencial de servicio.
 */
import {readFileSync, writeFileSync, mkdirSync} from 'node:fs';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

import {GeminiClient} from '../../04_imp/servicio_whatsapp/src/gemini-client.js';
import {validateCatalog} from '../../04_imp/servicio_whatsapp/src/catalog.js';
import {systemPrompt, outputSchema, userContent} from '../../04_imp/servicio_whatsapp/src/llm-prompt.js';
import {interpretOutput} from '../../04_imp/servicio_whatsapp/src/analysis.js';

const AQUI = dirname(fileURLToPath(import.meta.url));
const MODELO_POR_OMISION = 'gemini-3.1-flash-lite';

/** CSV con punto y coma (como lo guarda Excel en español), con comillas y saltos de línea dentro de los campos. */
export function leerCsv(texto) {
  texto = texto.replace(/^﻿/, '');
  const filas = [];
  let fila = [], campo = '', comillas = false;
  for (let i = 0; i < texto.length; i++) {
    const c = texto[i];
    if (comillas) {
      if (c === '"' && texto[i + 1] === '"') { campo += '"'; i++; }
      else if (c === '"') comillas = false;
      else campo += c;
    } else if (c === '"') comillas = true;
    else if (c === ';') { fila.push(campo); campo = ''; }
    else if (c === '\n' || c === '\r') {
      if (c === '\r' && texto[i + 1] === '\n') i++;
      fila.push(campo); campo = '';
      if (fila.some(x => x !== '')) filas.push(fila);
      fila = [];
    } else campo += c;
  }
  if (campo !== '' || fila.length) { fila.push(campo); if (fila.some(x => x !== '')) filas.push(fila); }
  const [cabecera, ...datos] = filas;
  return datos.map(f => Object.fromEntries(cabecera.map((c, i) => [c.trim(), (f[i] ?? '').trim()])));
}

/** Los mensajes de la muestra, con sus avisos esperados como «Surtidor|Combustible|ESTADO». */
export function leerMuestra(texto) {
  return leerCsv(texto).map(f => ({
    id: f.id, fecha: f.fecha, texto: f.texto,
    esperados: f.avisos_esperados ? f.avisos_esperados.split(';').map(a => a.trim()).filter(Boolean) : [],
    motivo: f.motivo_descarte || null
  }));
}

const llave = a => `${a.surtidor}|${a.combustible}|${a.estado}`;

/**
 * Analiza la muestra por lotes con `analizar` (el LLM) y compara con lo anotado. Cada mensaje pasa después por el
 * validador del servicio, uno por uno, para saber qué aviso salió de cada mensaje.
 */
export async function medir({mensajes, catalogo, analizar, lote = 20, uso = () => null}) {
  const porMensaje = new Map();
  const lotes = [];
  for (let i = 0; i < mensajes.length; i += lote) {
    const grupo = mensajes.slice(i, i + lote);
    const inicio = Date.now();
    const salida = await analizar({system: systemPrompt(catalogo), user: userContent(grupo),
      schema: outputSchema(catalogo, grupo.length)});
    lotes.push({mensajes: grupo.length, ms: Date.now() - inicio, uso: uso()});
    grupo.forEach((m, j) => {
      const id = `m${j + 1}`;
      const propios = {avisos: (salida.avisos ?? []).filter(a => a?.mensaje === id).map(a => ({...a, mensaje: 'm1'})),
        descartados: (salida.descartados ?? []).filter(d => d?.mensaje === id).map(d => ({...d, mensaje: 'm1'}))};
      const final = interpretOutput(propios, [m], catalogo).avisos;
      porMensaje.set(m.id, {llm: propios.avisos.map(llave), final: final.map(llave)});
    });
  }
  return {lotes, resultado: comparar(mensajes, porMensaje)};
}

/**
 * CP-127 se mide con dos números (mínimos del equipo, 28/11/2026):
 * - precisión de los avisos: de los avisos que el servicio manda al backend, cuántos tienen bien el surtidor, el
 *   combustible y el estado (mínimo 85 %);
 * - descartes: de los mensajes inútiles (preguntas, charla, ambiguos), cuántos no producen ningún aviso (mínimo 90 %).
 * La cobertura (de los avisos anotados, cuántos encontró) se informa aparte: el validador es conservador a propósito
 * (RN-06.9) y deja pasar avisos de menos antes que uno falso.
 */
export function comparar(mensajes, porMensaje) {
  const medir = clave => {
    let esperados = 0, aciertos = 0, deMas = 0, inutiles = 0, bienDescartados = 0, enviados = 0;
    const errores = [];
    for (const m of mensajes) {
      const obtenidos = new Set(porMensaje.get(m.id)?.[clave] ?? []);
      const esperadosM = new Set(m.esperados);
      enviados += obtenidos.size;
      if (esperadosM.size === 0) {
        inutiles++;
        deMas += obtenidos.size;
        if (obtenidos.size === 0) bienDescartados++;
        else errores.push({id: m.id, esperado: [], obtenido: [...obtenidos]});
        continue;
      }
      esperados += esperadosM.size;
      const bien = [...esperadosM].filter(a => obtenidos.has(a)).length;
      aciertos += bien;
      deMas += [...obtenidos].filter(a => !esperadosM.has(a)).length;
      if (bien < esperadosM.size || obtenidos.size > bien) {
        errores.push({id: m.id, esperado: [...esperadosM], obtenido: [...obtenidos]});
      }
    }
    const pct = (a, b) => (b ? Math.round(1000 * a / b) / 10 : 0);
    return {avisosEnviados: enviados, avisosCorrectos: aciertos, precisionAvisos: pct(aciertos, enviados),
      avisosEsperados: esperados, avisosAcertados: aciertos, coberturaAvisos: pct(aciertos, esperados),
      avisosDeMas: deMas, mensajesInutiles: inutiles, bienDescartados,
      precisionDescartes: inutiles ? Math.round(1000 * bienDescartados / inutiles) / 10 : 0, errores};
  };
  return {cadenaCompleta: medir('final'), soloLlm: medir('llm')};
}

/** Avisos de una celda de tabla: «Las Vegas · Gasolina · DISPONIBLE», uno por línea. */
const celda = avisos => avisos.map(a => a.replaceAll('|', ' · ')).join('<br>');

function markdown(r) {
  const c = r.resultado.cadenaCompleta, l = r.resultado.soloLlm;
  const tokens = r.lotes.map(x => x.uso?.totalTokenCount).filter(Number.isFinite);
  const filas = [
    `# Medición del LLM con la muestra anotada (${r.fecha})`, '',
    `- Modelo: ${r.modelo}. Muestra: ${r.mensajes} mensajes en ${r.lotes.length} lotes de hasta ${r.lote}.`,
    `- Mínimos fijados por el equipo antes de medir: ${r.minimos.avisos} % de precisión en los avisos (de los avisos ` +
      `enviados, cuántos tienen bien surtidor, combustible y estado) y ${r.minimos.descartes} % de mensajes inútiles ` +
      'descartados. La cobertura se informa, pero no decide el caso de prueba.', '',
    '| | Precisión de los avisos | Inútiles bien descartados | Cobertura (avisos anotados encontrados) |',
    '|---|---|---|---|',
    `| Cadena completa (LLM y validador) | ${c.avisosCorrectos} de ${c.avisosEnviados} (${c.precisionAvisos} %) | ` +
      `${c.bienDescartados} de ${c.mensajesInutiles} (${c.precisionDescartes} %) | ` +
      `${c.avisosAcertados} de ${c.avisosEsperados} (${c.coberturaAvisos} %) |`,
    `| Solo el LLM | ${l.avisosCorrectos} de ${l.avisosEnviados} (${l.precisionAvisos} %) | ` +
      `${l.bienDescartados} de ${l.mensajesInutiles} (${l.precisionDescartes} %) | ` +
      `${l.avisosAcertados} de ${l.avisosEsperados} (${l.coberturaAvisos} %) |`, '',
    `**CP-127: ${r.cumple ? 'pasa' : 'NO pasa'}** (se mide con la cadena completa, que es lo que llega al backend).`, '',
    '## Consumo por lote', '',
    `- Tiempo por lote: ${r.lotes.map(x => (x.ms / 1000).toFixed(1) + ' s').join(', ')}.`,
    tokens.length ? `- Tokens por lote: ${tokens.join(', ')} (promedio ${Math.round(tokens.reduce((a, b) => a + b, 0) / tokens.length)}).`
      : '- El modelo no informó tokens.', '',
    '## Mensajes con diferencias (cadena completa)', '', '| Mensaje | Esperado | Obtenido |', '|---|---|---|',
    ...c.errores.map(e => `| ${e.id} | ${celda(e.esperado) || 'descartar'} | ${celda(e.obtenido) || 'descartado'} |`),
    '', 'El texto de cada mensaje está en `muestra/muestra_anotada.csv`; este reporte no lo copia.', ''];
  return filas.join('\n');
}

function argumento(nombre, porOmision) {
  const i = process.argv.indexOf(`--${nombre}`);
  return i > 0 ? process.argv[i + 1] : porOmision;
}

async function principal() {
  if (!process.env.LLM_API_KEY) {
    process.stderr.write('Falta LLM_API_KEY en el entorno.\n');
    return 2;
  }
  let catalogoCrudo;
  if (argumento('catalogo')) catalogoCrudo = JSON.parse(readFileSync(argumento('catalogo'), 'utf8'));
  else if (argumento('backend')) {
    const r = await fetch(`${argumento('backend').replace(/\/$/, '')}/monitoreo/surtidores`,
      {headers: {Authorization: `Bearer ${process.env.SERVICE_TOKEN ?? ''}`}});
    if (!r.ok) { process.stderr.write(`El backend respondió ${r.status} al pedir el catálogo.\n`); return 2; }
    catalogoCrudo = await r.json();
  } else { process.stderr.write('Indica --backend o --catalogo.\n'); return 2; }
  const catalogo = validateCatalog(catalogoCrudo);
  const mensajes = leerMuestra(readFileSync(resolve(argumento('muestra', join(AQUI, 'muestra/muestra_anotada.csv'))), 'utf8'));
  const modelo = process.env.LLM_MODEL || MODELO_POR_OMISION;
  const cliente = new GeminiClient({apiKey: process.env.LLM_API_KEY, model: modelo});
  const lote = Number(argumento('lote', 20));
  const minimos = {avisos: Number(argumento('minimo-avisos', 85)), descartes: Number(argumento('minimo-descartes', 90))};
  const {lotes, resultado} = await medir({mensajes, catalogo, lote, analizar: p => cliente.analyze(p),
    uso: () => cliente.ultimoUso ?? null});
  const c = resultado.cadenaCompleta;
  const reporte = {fecha: new Date().toISOString(), modelo, mensajes: mensajes.length, lote, minimos, lotes, resultado,
    cumple: c.precisionAvisos >= minimos.avisos && c.precisionDescartes >= minimos.descartes};
  const salida = resolve(argumento('salida', join(AQUI, 'resultados')));
  mkdirSync(salida, {recursive: true});
  const nombre = `medicion-${reporte.fecha.slice(0, 16).replace(/-/g, '').replace('T', '-').replace(':', '')}`;
  writeFileSync(join(salida, `${nombre}.json`), JSON.stringify(reporte, null, 2));
  writeFileSync(join(salida, `${nombre}.md`), markdown(reporte));
  process.stdout.write(markdown(reporte) + `\nReporte en ${join(salida, nombre)}.md y .json\n`);
  return reporte.cumple ? 0 : 1;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  principal().then(c => { process.exitCode = c; }, e => {
    process.stderr.write(`La medición falló: ${e?.code ?? 'ERROR'} ${e?.code ? '' : e?.message ?? ''}\n`);
    process.exitCode = 1;
  });
}
