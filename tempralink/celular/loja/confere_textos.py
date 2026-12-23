# Confere os limites da Play nos textos de textos.md:  python confere_textos.py
import os, re, sys

LIMITES = {'Nome': 30, 'Descrição curta': 80, 'Descrição completa': 4000}
s = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'textos.md'), encoding='utf-8').read()
vistos = [(t, b, LIMITES[t]) for t, b in re.findall(r'^### (.+?)\n+```\n(.*?)\n```', s, re.S | re.M)]
vistos += [('Notas ' + l, b, 500) for l, b in re.findall(r'<([a-z]{2}-[A-Z]{2})>\n(.*?)\n</\1>', s, re.S)]
ruins = [t for t, b, m in vistos if len(b) > m]
for t, b, m in vistos:
    print('%-20s %4d de %4d%s' % (t, len(b), m, '  PASSOU' if len(b) > m else ''))
sys.exit(1 if ruins or not vistos else 0)
