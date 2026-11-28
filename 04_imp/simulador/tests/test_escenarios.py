import io
import json
import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from simulador import escenarios
from tests.backend_falso import CREDENCIAL, BackendFalso

RUTAS = Path(__file__).resolve().parents[2] / "datos" / "rutas_referencia.json"


def resumen(peticiones=100, errores=0, estados_rutas=None, p95_rutas=200.0, bajo_3s=100.0):
    return {"peticiones": peticiones, "errores": errores,
            "operaciones": {"rutas": {"peticiones": 20, "estados": estados_rutas or {"200": 20}, "p95_ms": p95_rutas,
                                      "bajo_3s_pct": bajo_3s}}}


class Saturacion(unittest.TestCase):
    def test_sin_problemas_no_esta_saturado(self):
        self.assertEqual(escenarios.saturado(resumen()), [])

    def test_un_503_el_1_por_ciento_de_errores_o_rutas_lentas_es_saturacion(self):
        self.assertTrue(escenarios.saturado(resumen(estados_rutas={"200": 19, "503": 1})))
        self.assertTrue(escenarios.saturado(resumen(peticiones=100, errores=2)))
        self.assertFalse(escenarios.saturado(resumen(peticiones=100, errores=1)))
        self.assertTrue(escenarios.saturado(resumen(p95_rutas=3000)))

    def test_los_escenarios_respetan_los_limites_de_p18(self):
        for nombre, escalones in escenarios.ESCENARIOS.items():
            for e in escalones:
                self.assertLessEqual(e["usuarios"], 200, nombre)
                self.assertLessEqual(e["navegando"], e["usuarios"], nombre)
                self.assertLessEqual(e["eventos_por_minuto"], e["usuarios"] / 2, nombre)

    def test_cp151_y_cp152_con_lo_medido(self):
        normal = {"escenario": "normal", "escalones": [{"resumen": resumen(bajo_3s=96.0)}]}
        creciente = {"escenario": "creciente", "escalones": [
            {"usuarios": 50, "saturado": []}, {"usuarios": 100, "saturado": ["3 respuestas 503"]}]}
        casos = escenarios.evaluar([normal, creciente], responde=True)
        self.assertTrue(casos["CP-151"]["cumple"])
        self.assertTrue(casos["CP-152"]["cumple"])
        self.assertIn("se saturó con 100 usuarios", casos["CP-152"]["detalle"])
        self.assertFalse(escenarios.evaluar([normal, creciente], responde=False)["CP-152"]["cumple"])
        lento = {"escenario": "normal", "escalones": [{"resumen": resumen(bajo_3s=90.0)}]}
        self.assertFalse(escenarios.evaluar([lento], responde=True)["CP-151"]["cumple"])


class ContraBackendFalso(unittest.TestCase):
    def setUp(self):
        self.backend = BackendFalso()
        self.dir = Path(tempfile.mkdtemp())

    def tearDown(self):
        self.backend.cerrar()

    def correr(self, *argv, credencial=CREDENCIAL):
        salida, errores = io.StringIO(), io.StringIO()
        with mock.patch.dict(os.environ, {"SIMULACION_CREDENCIAL": credencial}):
            codigo = escenarios.main(["--backend", self.backend.direccion, "--rutas", str(RUTAS), "--carpeta",
                                      str(self.dir), "--prueba", "carga-escenarios", *argv], salida, errores)
        return codigo, salida.getvalue(), errores.getvalue()

    def test_creciente_sube_por_escalones_deja_el_reporte_y_borra_lo_simulado(self):
        # Escalones chicos: el backend falso es un solo proceso de Python y aquí se prueba la lógica, no la carga.
        chicos = [{"usuarios": u, "navegando": u // 2, "eventos_por_minuto": u // 2, "duracion_minutos": 3}
                  for u in (2, 4, 6, 8)]
        with mock.patch.dict(escenarios.ESCENARIOS, {"creciente": chicos}):
            codigo, salida, errores = self.correr("--escenario", "creciente", "--minutos", "0.5", "--reloj", "60")
        self.assertEqual(codigo, 0, errores + salida)
        datos = json.loads((self.dir / "carga-escenarios-creciente.json").read_text(encoding="utf-8"))
        self.assertEqual([e["usuarios"] for e in datos["escenarios"][0]["escalones"]], [2, 4, 6, 8])
        self.assertTrue(datos["backend_responde"])
        self.assertIn("no se saturó hasta 8", datos["casos"]["CP-152"]["detalle"])
        self.assertTrue(self.backend.de("/simulacion/borrar"), "al terminar borra los datos simulados")
        self.assertEqual({p[2]["pruebaId"] for p in self.backend.de("/sesion/prueba")}, {"carga-escenarios-creciente", "carga-escenarios-fin"})
        md = (self.dir / "carga-escenarios-creciente.md").read_text(encoding="utf-8")
        self.assertIn("| creciente | 8 |", md)
        self.assertNotIn(CREDENCIAL, salida + md + json.dumps(datos))

    def test_sin_credencial_no_corre(self):
        codigo, _, errores = self.correr("--escenario", "normal", credencial="")
        self.assertEqual(codigo, 2)
        self.assertIn("SIMULACION_CREDENCIAL", errores)
        self.assertEqual(self.backend.pedidos, [])


if __name__ == "__main__":
    unittest.main()
