"""gen_all.py — gera todas as meshes do Vermelho RP e valida no final.

Roda, na ordem:
  gen_vehicles.py     veiculo_carro_popular, veiculo_moto, veiculo_van
  gen_city_props.py   poste, placa, banco, lixeira, hidrante, caixa, cone, cerca
  gen_buildings.py    predio_bloco, casa_simples, loja_fachada
  gen_characters.py   r6_cabeca, r6_torso, r6_braco, r6_perna, r6_conjunto
  validate_meshes.py  confere os .obj gerados

Uso:  python3 scripts/build/gen_all.py
"""

import os
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))

SCRIPTS = [
    "gen_vehicles.py",
    "gen_city_props.py",
    "gen_buildings.py",
    "gen_characters.py",
]


def main():
    for nome in SCRIPTS:
        caminho = os.path.join(AQUI, nome)
        r = subprocess.run([sys.executable, caminho])
        if r.returncode != 0:
            print("\nFALHOU em %s" % nome)
            return 1
    print("\n" + "=" * 78)
    print("validando os arquivos gerados...\n")
    r = subprocess.run([sys.executable, os.path.join(AQUI, "validate_meshes.py")])
    return r.returncode


if __name__ == "__main__":
    sys.exit(main())
