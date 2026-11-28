"""T-110 (#91): busca secretos en todo el historial de git (todas las ramas), línea agregada por línea agregada.

Uso, desde la raíz del repositorio, con todas las ramas traídas (git fetch --all):
    python3 06_proyect/servidor/scripts/buscar-secretos.py

Imprime commit, archivo y tipo de hallazgo, con el valor tapado: nunca el secreto. Sale con 1 si encuentra algo.
Una «credencial asignada» solo cuenta si el valor parece aleatorio (letras y números mezclados, 16 o más
caracteres); los nombres de variables, los textos de ejemplo y los valores de las pruebas no cuentan."""
import re, subprocess, sys, collections
PATRONES = {
    'clave de Google/Gemini (AIza…)': re.compile(r'AIza[0-9A-Za-z_\-]{35}'),
    'llave privada': re.compile(r'-----BEGIN (?:RSA |EC |OPENSSH |DSA )?PRIVATE KEY-----'),
    'token de GitHub': re.compile(r'gh[pousr]_[0-9A-Za-z]{36}'),
    'JWT firmado': re.compile(r'eyJ[0-9A-Za-z_\-]{10,}\.eyJ[0-9A-Za-z_\-]{10,}\.[0-9A-Za-z_\-]{10,}'),
    'token secreto de Mapbox (sk.)': re.compile(r'\bsk\.eyJ[0-9A-Za-z_\-\.]{20,}'),
    'credencial asignada': re.compile(r'(?i)\b(JWT_SECRET|SERVICE_CREDENTIAL|SERVICE_TOKEN|LLM_API_KEY|GEMINI_API_KEY|DB_PASSWORD|POSTGRES_PASSWORD|SIMULACION_CREDENCIAL|password|secret|api[_-]?key|token)\b\s*[:=]\s*["\']?([^\s"\'#$<{]{12,})'),
    'cuenta de servicio de Google': re.compile(r'"private_key_id"\s*:'),
}
# Valores de ejemplo o de prueba, que no son secretos reales.
INOCENTES = re.compile(r'(?i)solo[-_]?para|de[-_]?prueba|ejemplo|example|falsa|falso|fake|dummy|changeme|xxxxx|local-solo|test|placeholder|\.\.\.|tu[-_]|<|\$\{|read -|Read-Host')
def pareceAleatorio(valor):
    """Un secreto real se ve como «k3J9…»: largo, con letras y números, y no como un nombre de variable."""
    if len(valor) < 16 or '(' in valor or re.fullmatch(r'[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_()]*)+.*', valor):
        return False
    if re.fullmatch(r'[A-Z0-9_]+', valor):  # MAYÚSCULAS_CON_GUION: un marcador como TOKEN_DE_PRUEBA
        return False
    return bool(re.search(r'[A-Za-z]', valor) and re.search(r'\d', valor))


cmd = ['git', 'log', '--all', '-p', '--no-color', '--unified=0', '--format=COMMIT %H']
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True, errors='replace')
commit = archivo = None
hallazgos = collections.OrderedDict()
for linea in proc.stdout:
    if linea.startswith('COMMIT '):
        commit = linea.split()[1][:7]; continue
    if linea.startswith('+++ b/'):
        archivo = linea[6:].rstrip(); continue
    if not linea.startswith('+') or linea.startswith('+++'):
        continue
    for nombre, p in PATRONES.items():
        for m in p.finditer(linea):
            valor = m.group(m.lastindex or 0)
            if nombre == 'credencial asignada' and (INOCENTES.search(linea) or not pareceAleatorio(valor)):
                continue
            clave = (archivo, nombre, valor)
            if clave not in hallazgos:
                hallazgos[clave] = commit
print(f'Commits revisados: {subprocess.run(["git","rev-list","--all","--count"],capture_output=True,text=True).stdout.strip()}')
print(f'Ramas: {subprocess.run(["git","branch","-r"],capture_output=True,text=True).stdout.count(chr(10))}')
print(f'Hallazgos: {len(hallazgos)}')
for (archivo, nombre, valor), commit in hallazgos.items():
    tapado = valor[:4] + '…' + f'({len(valor)} caracteres)'
    print(f'- {commit} {archivo}: {nombre} {tapado}')
sys.exit(1 if hallazgos else 0)
