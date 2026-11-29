"""Quita los datos personales de los chats exportados de WhatsApp, línea por línea (no cambia el número de líneas,
porque V2__surtidores_tarija.sql cita líneas de Chat1.txt): el remitente pasa a «Persona N» y los teléfonos del texto
a «[número]». También tapa los nombres con «~» de los avisos del sistema («Se añadió a ~ Nombre»)."""
import re, sys
CABECERAS = [
    re.compile(r'^(\[\d{1,2}/\d{1,2}/\d{2}, \d{1,2}:\d{2}:\d{2}\s*[AP]M\] )([^:]+?)(: .*)$'),
    re.compile(r'^(\d{1,2}/\d{1,2}/\d{2}, \d{1,2}:\d{2} - )([^:]+?)(: .*)$'),
]
TELEFONO = re.compile(r'(?:\+|@)?591[\s\-]?[67]\d{3}[\s\-]?\d{4}\b|\b[67]\d{3}[\s\-]?\d{4}\b')
MENCION = re.compile(r'@~\S+(?: [A-ZÁÉÍÓÚÑ]\S*)*')
TILDE = re.compile(r'~\s?[^\s:,.][^:\n]*?(?=$| se | creó| cambió| salió| añadió| eliminó| te | ha |,)')
personas = {}
def persona(nombre):
    nombre = nombre.strip()
    if nombre not in personas:
        personas[nombre] = f'Persona {len(personas) + 1}'
    return personas[nombre]
for ruta in sys.argv[1:]:
    personas.clear()
    lineas = open(ruta, encoding='utf-8', newline='').read().split('\n')
    salida = []
    for linea in lineas:
        limpia = linea.replace(' ', ' ').replace('‎', '')
        for p in CABECERAS:
            m = p.match(limpia)
            if m:
                linea = m.group(1) + persona(m.group(2)) + MENCION.sub('@[persona]', m.group(3))
                break
        else:
            linea = TILDE.sub('~ [persona]', linea)
        salida.append(TELEFONO.sub('[número]', linea))
    open(ruta, 'w', encoding='utf-8', newline='').write('\n'.join(salida))
    print(f'{ruta}: {len(lineas)} líneas, {len(personas)} remitentes distintos')
