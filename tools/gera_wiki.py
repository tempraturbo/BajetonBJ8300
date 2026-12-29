"""Gera a aba Wiki do GitHub a partir de docs/wiki, que é a fonte (versionada e conferida com o resto do repositório).

Uso: python -I tools/gera_wiki.py <pasta do clone de https://github.com/tempraturbo/BajetonBJ8300.wiki.git>

Apaga os .md da pasta e escreve uma página por arquivo de docs/wiki, com o _Sidebar.md e o _Footer.md. Nas páginas, o
título (o "# " do alto) sai, porque a wiki já mostra o nome da página; os links para outra página de docs/wiki viram o
nome dela na wiki, as imagens de docs/imagens vão pelo raw.githubusercontent.com e o resto do repositório vai pelo
github.com. Link para arquivo que não existe, ou para um .md de docs/wiki fora da tabela, para o script. Depois:
git add -A, commit e push no clone da wiki.

Os manuais (MANUAIS) têm o índice no alto, entre os marcadores INDICE_INI e INDICE_FIM, tirado dos títulos ## e ###,
e o mesmo índice vai para a lateral. Mudou um título: python -I tools/gera_wiki.py --indices refaz os índices em
docs/wiki; a geração para se algum estiver desatualizado."""
import html
import os
import posixpath
import re
import subprocess
import sys
import unicodedata
from urllib.parse import quote

REPO = 'https://github.com/tempraturbo/BajetonBJ8300'
RAW = 'https://raw.githubusercontent.com/tempraturbo/BajetonBJ8300/main/'
DOAR = 'https://www.paypal.com/donate/?hosted_button_id=2VPWYBMKBSJX6'
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# arquivo de docs/wiki -> página da wiki, na ordem do menu lateral
PAGINAS = {
    'README.md': ('Home', '📖 Início'),
    'radio.md': ('Funções-do-rádio', '📻 Funções do rádio'),
    'gravar.md': ('Gravar-o-firmware', '📥 Gravar o firmware'),
    'ksun-hf123d.md': ('Usar-no-KSUN-HF123D', '📟 No KSUN HF123D'),
    'bj-7800.md': ('Usar-no-BJ-7800', '📟 No BJ-7800'),
    'tempra-link.md': ('Manual-do-Tempra-Link', '💻 Manual do Tempra Link'),
    'celular.md': ('Tempra-Link-no-Android', '📱 Tempra Link no Android'),
    'chirp.md': ('Usando-o-CHIRP', '🔌 Usando o CHIRP'),
    'versoes.md': ('Versões', '🗂️ Versões'),
    'desenvolvimento.md': ('Desenvolvimento', '🛠️ Desenvolvimento'),
    'README.en.md': ('English', '📖 Start'),
    'radio.en.md': ('Radio-features', "📻 The radio's features"),
    'gravar.en.md': ('Flashing-the-firmware', '📥 Flashing the firmware'),
    'ksun-hf123d.en.md': ('Using-it-on-the-KSUN-HF123D', '📟 On the KSUN HF123D'),
    'bj-7800.en.md': ('Using-it-on-the-BJ-7800', '📟 On the BJ-7800'),
    'tempra-link.en.md': ('Tempra-Link-manual', '💻 Tempra Link manual'),
    'celular.en.md': ('Tempra-Link-on-Android', '📱 Tempra Link on Android'),
    'chirp.en.md': ('Using-CHIRP', '🔌 Using CHIRP'),
    'versoes.en.md': ('Versions', '🗂️ Versions'),
    'desenvolvimento.en.md': ('Development', '🛠️ Development'),
}


# As páginas que são manuais: o índice delas vai no alto da própria página (entre os marcadores, refeito pelo
# --indices) e na lateral da wiki, com as seções abaixo do nome da página e as subseções de cada uma abrindo e fechando.
MANUAIS = ('radio.md', 'tempra-link.md', 'celular.md', 'radio.en.md', 'tempra-link.en.md', 'celular.en.md')
INDICE_INI = '<!-- indice: gerado pelo tools/gera_wiki.py --indices; não editar à mão -->'
INDICE_FIM = '<!-- /indice -->'
INDICE = re.compile(re.escape(INDICE_INI) + r'\n.*?' + re.escape(INDICE_FIM), re.S)


def slug(titulo):
    """A âncora que o GitHub dá a um título: minúsculas, só letras, números, - e _, espaço vira -."""
    t = titulo.strip().lower()
    t = ''.join(c for c in t if c in '-_ ' or unicodedata.category(c)[0] in 'LN')
    return t.replace(' ', '-')


def secoes(texto):
    """Os títulos ## e ### da página, fora dos blocos de código e sem o do próprio índice: [(título, âncora, [(título,
    âncora)])]. O número do item ("14-2 MODE", "4.1 A grade") sai do nome do ###, que no índice fica abaixo da seção."""
    saida, vistos = [], {}
    fora = re.sub(r'^```.*?^```[ \t]*$', '', texto, flags=re.M | re.S)
    for nivel, titulo in re.findall(r'^(#{2,3}) (.+?)[ \t]*$', fora, flags=re.M):
        base = slug(titulo)
        n = vistos.get(base, 0)
        vistos[base] = n + 1
        ancora = base if n == 0 else f'{base}-{n}'
        if nivel == '##':
            if not titulo.startswith('📑'):
                saida.append((titulo, ancora, []))
        elif saida:
            saida[-1][2].append((re.sub(r'^\d+[-.]\d+ ', '', titulo), ancora))
    return saida


def indice_md(texto):
    linhas = [INDICE_INI]
    for titulo, ancora, filhos in secoes(texto):
        sub = ' · '.join(f'[{t}](#{a})' for t, a in filhos)
        linhas.append(f'- [{titulo}](#{ancora})' + (f': {sub}' if sub else ''))
    return '\n'.join(linhas + [INDICE_FIM])


def indices(gravar):
    """Refaz (gravar) ou confere o índice no alto de cada manual. Devolve os que estavam desatualizados."""
    velhos = []
    for arq in MANUAIS:
        caminho = os.path.join(RAIZ, 'docs', 'wiki', arq)
        with open(caminho, encoding='utf-8', newline='') as f:
            bruto = f.read()
        nl = '\r\n' if '\r\n' in bruto else '\n'
        texto = bruto.replace('\r\n', '\n')
        if texto.count(INDICE_INI) != 1:
            sys.exit(f'{arq}: sem o marcador do índice ({INDICE_INI})')
        novo = INDICE.sub(lambda m: indice_md(texto), texto)
        if novo != texto:
            velhos.append(arq)
            if gravar:
                with open(caminho, 'w', encoding='utf-8', newline='') as f:
                    f.write(novo.replace('\n', nl))
    return velhos


def lateral(arq, nome):
    """O índice de um manual na lateral: as seções, e as subseções de cada uma num <details> que abre e fecha."""
    with open(os.path.join(RAIZ, 'docs', 'wiki', arq), encoding='utf-8') as f:
        texto = f.read().replace('\r\n', '\n')
    url = f'{REPO}/wiki/{quote(nome)}#'
    itens = []
    for titulo, ancora, filhos in secoes(texto):
        link = f'<a href="{url}{ancora}">{html.escape(titulo)}</a>'
        if filhos:
            sub = ''.join(f'<li><a href="{url}{a}">{html.escape(t)}</a></li>' for t, a in filhos)
            itens.append(f'<li><details><summary>{link}</summary><ul>{sub}</ul></details></li>')
        else:
            itens.append(f'<li>{link}</li>')
    return '<ul>' + ''.join(itens) + '</ul>'


def converte(alvo):
    if re.match(r'[a-z]+:', alvo) or alvo.startswith('#'):
        return alvo
    caminho, _, ancora = alvo.partition('#')
    ancora = '#' + ancora if ancora else ''
    real = posixpath.normpath(posixpath.join('docs/wiki', caminho))
    if real.startswith('docs/wiki/') and real.endswith('.md'):
        return quote(PAGINAS[real[len('docs/wiki/'):]][0]) + ancora
    disco = os.path.join(RAIZ, *real.split('/'))
    if not os.path.exists(disco):
        sys.exit(f'link para o que não existe: {alvo}')
    if real.startswith('docs/imagens/'):
        return RAW + real
    if real == 'README.md':
        return REPO + ancora
    return f'{REPO}/{"tree" if os.path.isdir(disco) else "blob"}/main/{real}{ancora}'


def pagina(texto):
    texto = re.sub(r'\A# [^\n]*\n\n?', '', texto)
    partes = re.split(r'(^```[^\n]*\n.*?^```[ \t]*$)', texto, flags=re.M | re.S)
    for i in range(0, len(partes), 2):                  # fora dos blocos de código
        partes[i] = re.sub(r'(\]\()([^)\s]+)(\))', lambda m: m[1] + converte(m[2]) + m[3], partes[i])
        partes[i] = re.sub(r'((?:href|src)=")([^"]+)(")', lambda m: m[1] + converte(m[2]) + m[3], partes[i])
    return ''.join(partes)


def menu(idioma):
    """As páginas de um idioma na lateral, em HTML (os <details> dos manuais não vão dentro de lista em Markdown)."""
    itens = []
    for arq, (nome, titulo) in PAGINAS.items():
        if arq.endswith('.en.md') == (idioma == 'en'):
            link = f'<a href="{REPO}/wiki/{quote(nome)}">{html.escape(titulo)}</a>'
            itens.append(f'<li>{link}{lateral(arq, nome) if arq in MANUAIS else ""}</li>')
    return '<ul>\n' + '\n'.join(itens) + '\n</ul>'


def main(destino):
    for nome in os.listdir(destino):
        if nome.endswith('.md'):
            os.remove(os.path.join(destino, nome))
    commit = subprocess.run(['git', '-C', RAIZ, 'rev-parse', '--short', 'HEAD'], capture_output=True, text=True,
                            check=True).stdout.strip()
    saida = {}
    for arq, (nome, _) in PAGINAS.items():
        with open(os.path.join(RAIZ, 'docs', 'wiki', arq), encoding='utf-8') as f:
            saida[nome] = pagina(f.read().replace('\r\n', '\n'))
    sobra = set(n for n in os.listdir(os.path.join(RAIZ, 'docs', 'wiki')) if n.endswith('.md')) - set(PAGINAS)
    if sobra:
        sys.exit(f'páginas de docs/wiki fora da tabela: {sorted(sobra)}')
    velhos = indices(gravar=False)
    if velhos:
        sys.exit(f'índice desatualizado em {velhos}: rode python -I tools/gera_wiki.py --indices e commite')
    saida['_Sidebar'] = (f'**[🏠 Página do projeto / Project page]({REPO})**\n\n**Português**\n\n{menu("pt")}\n\n'
                         f'**English**\n\n{menu("en")}\n\n**[💚 Doar / Donate]({DOAR})**\n')
    saida['_Footer'] = (f'Esta wiki é gerada de [`docs/wiki`]({REPO}/tree/main/docs/wiki) (commit `{commit}`): as '
                        f'mudanças entram por lá. · This wiki is generated from `docs/wiki` (commit `{commit}`): changes '
                        f'go in there. · [💚 Doar / Donate]({DOAR})\n')
    for nome, texto in saida.items():
        with open(os.path.join(destino, nome + '.md'), 'w', encoding='utf-8', newline='\n') as f:
            f.write(texto)
    print(f'{len(saida)} arquivos em {destino}, de docs/wiki no commit {commit}')


if __name__ == '__main__':
    if sys.argv[1] == '--indices':
        print('índices refeitos:', indices(gravar=True) or 'nenhum (já estavam em dia)')
    else:
        main(sys.argv[1])
