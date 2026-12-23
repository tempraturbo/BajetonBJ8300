# Gera as imagens da Play Store a partir das capturas da demonstração do app, em português e inglês.
#
#   python gera_graficos.py
#
# Entra:  capturas\<pt|en>\<n>.png        capturas do celular (1080 x 2340), da demonstração
#         ..\TempraLinkCelular.Artwork    o ícone do app, em desenho vetorial
# Sai:    graficos\icone.png              512 x 512
#         graficos\<pt-BR|en-US>\destaque.png  1024 x 500, a imagem de recurso
#         graficos\<pt-BR|en-US>\<n>.png       1080 x 1920
#
# Cada imagem é uma página HTML desenhada pelo Edge (ou Brave) sem janela, numa pasta temporária.
import base64, html, os, re, struct, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor

RAIZ = os.path.dirname(os.path.abspath(__file__))
ARTE = os.path.join(RAIZ, '..', 'TempraLinkCelular.Artwork', 'Android')
NAVEGADORES = [r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
               r'C:\Program Files\BraveSoftware\Brave-Browser\Application\brave.exe']
BARRA = 92   # a barra de status do celular, que sai da captura

SLIDES = {
    'pt-BR': [
        ('O rádio no seu celular', 'controle remoto pelo Bluetooth'),
        ('Programe os canais', 'busque, edite e grave sem cabo'),
        ('16 bancos com nome', 'um grupo de canais para cada uso'),
        ('Todos os ajustes', 'o menu inteiro do rádio, com busca'),
        ('O ROGER é seu', 'melodia, MIDI ou som em MP3'),
        ('Backups à mão', 'guarde, compartilhe e volte'),
    ],
    'en-US': [
        ('The radio on your phone', 'remote control over Bluetooth'),
        ('Program your channels', 'search, edit and write, no cable'),
        ('16 named banks', 'a group of channels for each use'),
        ('Every setting', 'the whole radio menu, searchable'),
        ('Your own ROGER', 'a melody, MIDI or an MP3 sound'),
        ('Backups at hand', 'keep, share and restore'),
    ],
}
DESTAQUE = {
    'pt-BR': ('Controle e programe o BJ-8300<br>pelo Bluetooth', ['Controle remoto', 'Canais e bancos', 'Backups'],
              'Para rádios com o firmware TEMPRA'),
    'en-US': ('Control and program the BJ-8300<br>over Bluetooth', ['Remote control', 'Channels and banks', 'Backups'],
              'For radios running the TEMPRA firmware'),
}
CAPTURAS = {'pt-BR': 'pt', 'en-US': 'en'}

CSS = '''
* { margin: 0; padding: 0; box-sizing: border-box; }
html, body { height: 100%; overflow: hidden; }
body { font-family: "Segoe UI", system-ui, sans-serif; color: #E8F2EC; background:
  radial-gradient(circle at 80% 6%, rgba(52,211,153,.30), rgba(52,211,153,0) 44%),
  radial-gradient(circle at 8% 96%, rgba(251,191,36,.13), rgba(251,191,36,0) 42%),
  linear-gradient(160deg, #16302A 0%, #0F1D18 48%, #080D0B 100%); }
.telefone { position: absolute; background: #030504; overflow: hidden;
  box-shadow: 0 40px 90px rgba(0,0,0,.6), 0 0 0 2px rgba(232,242,236,.14); }
.telefone div { width: 100%; height: 100%; overflow: hidden; }
.telefone img { display: block; width: 100%; }
'''


def data_uri(caminho):
    with open(caminho, 'rb') as f:
        return 'data:image/png;base64,' + base64.b64encode(f.read()).decode()


def telefone(captura, x, y, largura, borda, raio, extra=''):
    """O celular com a captura inteira, sem a barra de status; a altura segue a proporção dela."""
    with open(captura, 'rb') as f:
        w, h = struct.unpack('>II', f.read(24)[16:24])   # do IHDR do PNG
    escala = (largura - 2 * borda) / w
    altura = round((h - BARRA) * escala + 2 * borda)
    return (f'<div class="telefone" style="left:{x}px;top:{y}px;width:{largura}px;height:{altura}px;padding:{borda}px;'
            f'border-radius:{raio}px;{extra}"><div style="border-radius:{raio - borda}px">'
            f'<img style="margin-top:-{BARRA * escala:.1f}px" src="{data_uri(captura)}"></div></div>')


def icone_svg():
    """O ícone adaptativo do app (o fundo e o desenho), com o corte de 72 dos 108 que o Android mostra."""
    ler = lambda n: open(os.path.join(ARTE, n), encoding='utf-8').read()
    fundo = re.search(r'fillColor="(#\w+)"', ler('FM_AdaptiveIcon_Background.xml')).group(1)
    tracos = re.findall(r'pathData="([^"]+)"\s+android:strokeColor="([^"]+)"\s+android:strokeWidth="([^"]+)"',
                        ler('FM_AdaptiveIcon_Foreground.xml'))
    if len(tracos) != 5:
        sys.exit('o desenho do ícone mudou: conferir o icone_svg')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72" width="100%" height="100%">'
            f'<rect width="108" height="108" fill="{fundo}"/>' +
            ''.join(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{e}" stroke-linecap="round" '
                    f'stroke-linejoin="round"/>' for d, c, e in tracos) + '</svg>')


def pagina(corpo, css=''):
    return f'<!doctype html><html><head><meta charset="utf-8"><style>{CSS}{css}</style></head><body>{corpo}</body></html>'


def slide(captura, titulo, sub):
    return pagina(f'<div class="legenda"><h1>{html.escape(titulo)}</h1><p>{html.escape(sub)}</p></div>' +
                  telefone(captura, 200, 420, 680, 16, 76), '''
.legenda { position: absolute; left: 50px; right: 50px; top: 110px; text-align: center; }
.legenda h1 { font-size: 80px; line-height: 1.1; font-weight: 800; letter-spacing: -1.5px; }
.legenda p { margin-top: 20px; font-size: 44px; color: #34D399; font-weight: 600; }''')


def destaque(captura, frase, chips, nota):
    return pagina(f'''<div class="marca"><div class="icone">{icone_svg()}</div><h1>Tempra Link</h1></div>
<p class="frase">{frase}</p><div class="chips">{''.join(f'<span>{html.escape(c)}</span>' for c in chips)}</div>
<p class="nota">{html.escape(nota)}</p>''' + telefone(captura, 716, 40, 250, 7, 34, 'transform:rotate(5deg);'), '''
.marca { position: absolute; left: 56px; top: 62px; display: flex; align-items: center; gap: 24px; }
.icone { width: 100px; height: 100px; border-radius: 26px; overflow: hidden; box-shadow: 0 0 0 2px rgba(52,211,153,.4); }
.marca h1 { font-size: 66px; font-weight: 800; letter-spacing: -1px; }
.frase { position: absolute; left: 56px; top: 196px; font-size: 36px; line-height: 1.25; font-weight: 600; color: #34D399; }
.chips { position: absolute; left: 56px; top: 316px; display: flex; gap: 12px; }
.chips span { font-size: 21px; font-weight: 600; padding: 9px 18px; border-radius: 99px;
  background: rgba(232,242,236,.09); border: 1px solid rgba(232,242,236,.2); }
.nota { position: absolute; left: 56px; top: 396px; font-size: 22px; color: #A9C2B5; }''')


def desenha(trabalho):
    saida, w, h, conteudo = trabalho
    navegador = next(n for n in NAVEGADORES if os.path.exists(n))
    os.makedirs(os.path.dirname(saida), exist_ok=True)
    if os.path.exists(saida):
        os.remove(saida)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as pasta:   # um perfil para cada, para rodarem juntos
        arq = os.path.join(pasta, 'pagina.html')
        with open(arq, 'w', encoding='utf-8') as f:
            f.write(conteudo)
        subprocess.run([navegador, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--force-device-scale-factor=1',
                        '--no-first-run', '--user-data-dir=' + os.path.join(pasta, 'perfil'), f'--window-size={w},{h}',
                        '--screenshot=' + saida, 'file:///' + arq.replace('\\', '/')],
                       check=True, timeout=60, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # o msedge.exe volta antes de a imagem estar pronta: espera o PNG inteiro (ele acaba no bloco IEND)
        limite = time.monotonic() + 30
        while not (os.path.exists(saida) and open(saida, 'rb').read()[-8:-4] == b'IEND'):
            if time.monotonic() > limite:
                sys.exit(f'{saida}: o navegador não gravou a imagem')
            time.sleep(0.2)
    with open(saida, 'rb') as f:
        feito = struct.unpack('>II', f.read(24)[16:24])
    if feito != (w, h):
        sys.exit(f'{saida}: saiu {feito}, e não {(w, h)}')
    return f'{os.path.relpath(saida, RAIZ)}  {w} x {h}  {os.path.getsize(saida) // 1024} KB'


def main():
    pasta = lambda *p: os.path.join(RAIZ, 'graficos', *p)
    trabalhos = [(pasta('icone.png'), 512, 512, pagina(icone_svg(), 'svg { display: block; width: 512px; height: 512px; }'))]
    for lingua, slides in SLIDES.items():
        capturas = [os.path.join(RAIZ, 'capturas', CAPTURAS[lingua], f'{n}.png') for n in range(1, len(slides) + 1)]
        trabalhos.append((pasta(lingua, 'destaque.png'), 1024, 500, destaque(capturas[0], *DESTAQUE[lingua])))
        trabalhos += [(pasta(lingua, f'{n}.png'), 1080, 1920, slide(c, *s)) for n, (c, s) in enumerate(zip(capturas, slides), 1)]
    with ThreadPoolExecutor(4) as fila:
        for linha in fila.map(desenha, trabalhos):
            print(linha)


if __name__ == '__main__':
    main()
