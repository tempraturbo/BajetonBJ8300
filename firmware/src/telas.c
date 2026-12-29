/* As outras telas no tema B (v37): menu, scan QT e radio; e, desde a v38, a tensao na partida.
 * Incluido no fim do tela.c (mesmo tela.o, na faixa .livre), usa as pecas da tela principal: a barra
 * de cima, as etiquetas, a fonte e o medidor. Tudo o que estas telas mostram e lido da RAM, nos
 * enderecos que o desenho de fabrica le (docs/mapa-da-tela.md, secao 13); cada endereco traz a
 * instrucao de fabrica que o le (o desmontado escreve h[base+i<<1] para base + i x 2):
 *  - menu (modo de tela 1), 0x01E489E0: titulo do item em 0x15494, numero em b[0x14BFA], tres
 *    linhas de opcao em 0x154AF (27 B cada, com o marcador de 0x01E487BC na frente: 02 10 no valor
 *    gravado, dois espacos nas outras opcoes, nada no nome, no "NONE" e no tipo 8), cursor na linha
 *    b[0x14C10], editando em b[0x14BF9], tipo em b[0x14C00] (7 editando = o editor de nome, que fica
 *    o de fabrica);
 *  - scan QT (modo 17), 0x01E45A82(rodando): o titulo e STOP ou SCANNING; e 0x01E45BD2(tipo, tom, do_codigo), desde a
 *    v186, o tom achado, que vem so do parametro (a RAM nao diz se e CTCSS ou DCS);
 *  - radio (modo 2): os enderecos dos RADIO_* abaixo.
 */
#define MENU_TITULO      0x00015494u
#define MENU_LINHAS      0x000154AFu
#define MENU_NUMERO      RAM(u8, 0x00014BFA)
#define MENU_CURSOR      RAM(u8, 0x00014C10)
#define MENU_EDITANDO    RAM(u8, 0x00014BF9)
#define MENU_TIPO        RAM(u8, 0x00014C00)

#define RADIO_BANDA      RAM(u8, 0x00012A1B)    /* b[0x129D8 + 67], 0x01E44FCE: 0 FM, 1 AM, 2 LSB, 3 USB, 4 CW */
#define RADIO_FAIXA_AM   RAM(u8, 0x00014CA5)    /* b[0x14680 + 1573], 0x01E45016: LW, MW, SW, USW */
#define RADIO_FREQ       RAM(u16, 0x00014CA6)   /* h[0x14680 + 787 << 1], 0x01E449DA: FM em 10 kHz, o resto em kHz */
#define RADIO_MEMORIAS   RAM(u8, 0x000129F9)    /* b[0x129D8 + 33], 0x01E44AD2: 1 = navegando pelas memorias */
#define RADIO_MEMORIA    RAM(u8, 0x00014CB4)    /* b[0x14680 + 1588], 0x01E44AE2 */
#define RADIO_SINAL      RAM(u8, 0x00014CCF)    /* b[0x14680 + 1615], 0x01E451A6 */
#define RADIO_NIVEL      RAM(u8, 0x00014CCE)    /* b[0x14680 + 1614], 0x01E451BA: o sinal / 6 ja desenhado */
#define RADIO_PASSO_AM   RAM(u8, 0x00012A6F)    /* b[0x129D8 + 151], 0x01E44D22 */
#define RADIO_PASSO_SSB  RAM(u8, 0x00012A6E)    /* b[0x129D8 + 150], 0x01E44D30 */
#define RADIO_LARGURA    RAM(u8, 0x00014CBA)    /* b[0x14680 + 1594], 0x01E44DC6 */
#define RADIO_LNA        RAM(u8, 0x00014CBB)    /* b[0x14680 + 1595], 0x01E44E4E */
#define RADIO_BFO        RAM(u16, 0x00014CBC)   /* h[0x14680 + 798 << 1], 0x01E44F16, com sinal */
#define RADIO_ITEM       RAM(u32, 0x00014CD4)   /* [0x14680 + 405 << 2], 0x01E4934A: 0 = a frequencia */
#define DIGITA_MODO      RAM(u8, 0x00014A36)    /* b[0x14680 + 950], 0x01E490A0: zeros na frente do digitado */
/* O editor de nome (tipo 7 editando): o texto e o tamanho sao os do digitado (DIGITOS, DIGITADOS), o
 * maximo e o mesmo byte do DIGITA_MODO (o get do item o grava, 0x01E3C732 e o nome_le do bancos.c). */
#define EDITOR_MODO      RAM(u8, 0x00014A38)    /* b[0x14680 + 952], 0x01E48724: 0 abc, 1 ABC, 2 123 (3 = pinyin, so em chines) */
#define EDITOR_DESENHADO RAM(u8, 0x00014686)    /* b[0x14680 + 6], 0x01E48732: o modo ja desenhado; 0xFF ao abrir (0x01E3AC52) */
#define EDITOR_MAX       DIGITA_MODO

FIRMWARE(LE_FLASH, 0x01E390AC);  void LE_FLASH(u32, void *, unsigned);
FIRMWARE(LE_TENSAO, 0x01E45FB0); unsigned LE_TENSAO(void);     /* o ADC da bateria (canal 6), 8 bits */

/* A parte [y0, y1) da tela cruza a janela aberta: as partes de fora nem se montam. */
#define NA_JANELA(y0, y1) (JAN_Y0 < (y1) && JAN_Y1 > (y0))

/* O lado em evidencia em resumo, para as telas que ocupam so a metade de baixo (menu e scan QT):
 * cartao baixo com selo, o texto da exibicao, o canal e a linha de informacoes. */
#define ALTURA_RESUMO 36

SEPARADA static void resumo(const struct estado *e, unsigned y)
{
    unsigned i = e->evidencia;
    const struct lado *l = &e->lado[i];
    char s[16];

    pinta(3, y, 157, y + ALTURA_RESUMO, COR_VERDE);
    pinta(4, y + 1, 156, y + ALTURA_RESUMO - 1, COR_CARTAO);
    pinta(8, y + 4, 19, y + 15, COR_VERDE);
    letra(11, y + 6, 'A' + LETRA(e, i), 1, COR_FUNDO);   /* a C no lado B e a C (v50) */
    if (!l->canal || l->exibicao == 1)
        frequencia(s, l->freq, 5);
    else if (l->exibicao == 0)
        nome_ou_sem(s, i);
    else
        texto_canal(s, l->canal);
    texto(24, y + 6, s, 1, COR_BRANCO);
    if (!l->canal)
        etiqueta(152, y + 4, "VFO", COR_CHIP_CANAL, COR_TEXTO, 1);
    else if (l->exibicao != 2) {
        texto_canal(s, l->canal);
        etiqueta(152, y + 4, s, COR_CHIP_CANAL, COR_TEXTO, 1);
    }
    informacoes(e, y + 20, 1);           /* com o NO TX, como no DUAL (v82) */
}

/* Texto no tamanho medio se couber na largura, senao em 1x (centrado na altura do medio). */
static void texto_medio(unsigned x, unsigned y, const char *s, unsigned largura_max, unsigned cor)
{
    if (largura(s, MEDIA) <= largura_max)
        texto(x, y, s, MEDIA, cor);
    else
        texto(x, y + 1, s, 1, cor);
}

/* Copia ate n caracteres de um texto da RAM (para em 0), sem os espacos do fim - alguns textos de
 * fabrica vem de "%-16s". Devolve o comprimento. */
static unsigned copia_ram(char *s, u32 a, unsigned n)
{
    unsigned c, i = 0;

    while (i < n && (c = RAM(u8, a + i)) != 0)
        s[i++] = c;
    while (i && s[i - 1] == ' ')
        i--;
    s[i] = 0;
    return i;
}

/* ---------- menu ---------- */

/* Os grupos do menu (v53). O menu principal tem dois niveis: a tabela (menu_tabela, que o montar.py
 * monta) traz primeiro os grupos, um item cada, e depois os itens de cada grupo, na ordem dos grupos,
 * tudo em ordem alfabetica. O firmware so conhece a tabela corrente, no estado do menu em 0x14BF4: o
 * ponteiro dela [+0], quantos itens [+4], editando [+5], o item [+6] e [+8], o numero digitado [+10] e
 * o tipo do item [+12] - o que a entrada do menu (0x01E4CBC4..0x01E4CBEC), os menus rapidos
 * (0x01E4B3DC..0x01E4B402) e as setas (0x01E49FA6..0x01E49FCC) escrevem. Entrar num grupo e por a
 * tabela dele ali, e voltar e por a dos grupos (os ganchos estao no tela.c). O nivel sai do ponteiro.
 * Cada grupo e um item de lista sem get nem set, com a quantidade de itens no maximo e os nomes deles
 * nas opcoes: o motor de menus monta as linhas com eles, que a tela B nao mostra nesse nivel.
 *
 * O menu do radio (v56) e o mesmo motor, no modo de menu, com uma de duas tabelas de fabrica (a
 * entrada, 0x01E49000: FM e AM numa, SSB e CW na outra, 532 B adiante) e quantos itens a banda tem
 * (0x01E3DE36: FM 2, AM 5, SSB e CW 6). Desde a v176 ele tem duas pastas, como o principal: a entrada poe a
 * tabela delas (radio_pastas, 2 itens), a primeira abre os ajustes da banda (as tabelas nos enderecos de fabrica, com
 * a contagem 1, 4 e 5) e a segunda a CH MEMORY do radio (NAME, DELETE e SAVE). */
#define MENU_TABELA       RAM(u32, 0x00014BF4)
#define MENU_CONTA        RAM(u8, 0x00014BF8)
#define MENU_ITEM         RAM(u16, 0x00014BFC)   /* o item de novo, fora da edicao (as setas, 0x01E49F78) */
#define MENU_DIGITADO     RAM(u16, 0x00014BFE)   /* o numero digitado (0x01E4A2CE) */
#define MENU_TEMPO_DIGITO RAM(u8, 0x00014C0C)    /* 15 a cada digito, e o tique o desce (0x01E4A326) */
#define TAM_ITEM          28
#define RADIO_PASTAS      0xFC                   /* menu_nivel(): as duas pastas do menu do radio (v176) */
#define RADIO             0xFD                   /* menu_nivel(): os ajustes da banda, no menu do radio (v56) */
#define RADIO_MEM         0xFE                   /* menu_nivel(): a CH MEMORY do radio (v176) */
#define FORA              0xFF                   /* menu_nivel(): uma tabela que nao e a nossa (os rapidos) */
#define MARCA_SEM_VALOR   1                      /* as marcas de cada item (v55, montar.py MENU_MARCAS) */
#define MARCA_DIRETO      128                    /* v151: o OK ja executa */
#define MARCA_VARIOS      2
#define MARCA_LISTA       8                      /* v140: lista de canais, com as setas e o EXIT dela */
#define MARCA_NOMEIA      4                      /* v138: o MEMCH abre o editor do nome depois do OK */
#define MARCA_BANKS       16                     /* v141: da pasta BANKS (lista_item, mensagem.c) */
#define MARCA_VFO         32                     /* v141: so vale no VFO, e no canal abre com o aviso */
#define MARCA_CANAL       64                     /* v141: so vale no canal, e no VFO abre com o aviso */
#define MARCAS_AVISO      (MARCA_LISTA | MARCA_VFO | MARCA_CANAL)
#ifdef PREVIA
#define RADIO_TAB_AJUSTES 0x01E61168u            /* as tabelas de fabrica do menu do radio (0x01E49026) */
#define RADIO_TAB_AJUSTES_SSB (RADIO_TAB_AJUSTES + 532)
#define RADIO_TAB_PASTAS  0x01E449C0u            /* onde o firmware as poe (o conferir.py, 4p): o Tempra Link as */
#define RADIO_TAB_MEMORIAS 0x01E449F8u           /* reconhece pelo ponteiro da tabela que o radio manda */
#else
/* v176: as nossas (tela.c), que o montar.py preenche: as duas pastas, a CH MEMORY e os ajustes de cada banda, estes
 * nos enderecos das de fabrica */
extern const unsigned char radio_pastas[], radio_memorias[], radio_ajustes[], radio_ajustes_ssb[];
#define RADIO_TAB_AJUSTES ((u32)radio_ajustes)
#define RADIO_TAB_AJUSTES_SSB ((u32)radio_ajustes_ssb)
#define RADIO_TAB_PASTAS  ((u32)radio_pastas)
#define RADIO_TAB_MEMORIAS ((u32)radio_memorias)
#endif
FIRMWARE(CONTA_RADIO, 0x01E3DE36); unsigned CONTA_RADIO(void);   /* os itens dos ajustes da banda: 1, 4 e 5 (v176) */

#ifdef PREVIA
unsigned previa_menu_grupos(void);
unsigned previa_menu_itens(unsigned g);
unsigned previa_menu_marcas(unsigned p);
unsigned previa_item_flags(u32 t, unsigned i);
const char *previa_item_nome(u32 t, unsigned i);
#define MENU_BASE         0x01E30000u
#define MENU_GRUPOS       previa_menu_grupos()
#define MENU_ITENS(g)     previa_menu_itens(g)
#define MENU_MARCAS(p)    previa_menu_marcas(p)
#define ITEM_FLAGS(t, i)  previa_item_flags(t, i)
#else
/* Os dois vetores que o montar.py preenche, no fim do tela.c. Lidos byte a byte: o item tem 28 B
 * sem alinhamento, e o compilador nao pode usar o conteudo que ele ve no fonte (0xFF e zeros). */
extern const unsigned char menu_tabela[], menu_textos[];
#define MENU_BASE         ((u32)menu_tabela)
#define MENU_GRUPOS       (((const volatile u8 *)menu_textos)[0])
#define MENU_MARCAS(p)    (((const volatile u8 *)menu_textos)[4 + (p)])
#define MENU_ITENS(g)     (RAM(u8, MENU_BASE + (g) * TAM_ITEM + 1) | RAM(u8, MENU_BASE + (g) * TAM_ITEM + 2) << 8)
#define ITEM_FLAGS(t, i)  RAM(u8, (t) + (i) * TAM_ITEM)
#endif

/* v198: o icone do grupo g do menu (as pastas da fonte, na ordem dos grupos: montar.py confere), num texto de uma letra
 * em s; FORA (o menu do radio) e qualquer outro, a pasta de sempre. */
static const char *icone_grupo(unsigned g, char *s)
{
    s[0] = (char)(g < MENU_GRUPOS ? ICONE_PASTA_APRS[0] + g : ICONE_PASTA[0]);
    s[1] = 0;
    return s;
}

/* O nome do item i da tabela t: o ponteiro em +11. (Ate a v173, o item de memoria do radio tinha o titulo montado por
 * funcao, 0x01E3D20E, o "FMMEMCH"; a v174 o troca pelo NAME, o DELETE e o SAVE.) */
static const char *item_nome(u32 t, unsigned i, char *s)
{
#ifdef PREVIA
    (void)s;
    return previa_item_nome(t, i);
#else
    u32 a = t + i * TAM_ITEM + 11;

    (void)s;
    return (const char *)(RAM(u8, a) | RAM(u8, a + 1) << 8 | RAM(u8, a + 2) << 16 | (u32)RAM(u8, a + 3) << 24);
#endif
}

/* Onde comecam os itens do grupo g na tabela (em itens): depois dos grupos e dos itens dos anteriores. */
static unsigned menu_inicio(unsigned g)
{
    unsigned p = MENU_GRUPOS, i;

    for (i = 0; i < g; i++)
        p += MENU_ITENS(i);
    return p;
}

/* 0 nos grupos, g + 1 dentro do grupo g; no menu do radio, RADIO_PASTAS, RADIO (os ajustes) ou RADIO_MEM; FORA em
 * outra tabela (os menus rapidos, que ficam como os de fabrica). */
static unsigned menu_nivel(void)
{
    u32 t = MENU_TABELA;
    unsigned g, n = MENU_GRUPOS, p = n;

    if (t == MENU_BASE)
        return 0;
    if (t == RADIO_TAB_PASTAS)
        return RADIO_PASTAS;
    if (t == RADIO_TAB_AJUSTES || t == RADIO_TAB_AJUSTES_SSB)
        return RADIO;
    if (t == RADIO_TAB_MEMORIAS)
        return RADIO_MEM;
    for (g = 0; g < n; g++) {
        if (t == MENU_BASE + p * TAM_ITEM)
            return g + 1;
        p += MENU_ITENS(g);
    }
    return FORA;
}

/* As marcas do item do menu (v55); no menu rapido do SAVE (v140, o 3 segurado), as do SAVE da pasta. */
#define TABELA_RAPIDA 0x01E5E5ACu
unsigned lista_item(void);
unsigned em_canal(void);
unsigned marcas_do_item(void)
{
    unsigned n = menu_nivel();

    if (MENU_TABELA == TABELA_RAPIDA)
        return MARCA_LISTA | MARCA_NOMEIA;
    if (n == RADIO_MEM)                /* v174: NAME, DELETE e SAVE, as marcas dos do CH MEMORY */
        return MARCA_LISTA | (MENU_NUMERO == 1 ? MARCA_VARIOS : MARCA_NOMEIA);
    return n == 0 || n >= RADIO_PASTAS ? 0 : MENU_MARCAS((MENU_TABELA - MENU_BASE) / TAM_ITEM + MENU_NUMERO);
}

/* Uma lista aberta, ou o aviso no lugar de um item que so vale num modo: as setas e o EXIT sao os das listas. */
static unsigned na_lista_aberta(void)
{
    unsigned m = marcas_do_item();

    return MENU_EDITANDO == 1 && ((m & MARCA_LISTA) || ((m & MARCAS_AVISO) && MENU_TIPO == 8));
}

/* A janela de pasta (v55): escolhendo o grupo, e escolhendo o item dentro dele ou no menu do radio -
 * tudo menos o item aberto (editando) e as tabelas que nao sao as nossas. */
/* v176: no codigo morto do desenho do radio, que so o nosso codigo chama (o .livre acabou) */
__attribute__((section(".mortos34.tela.text"), noinline)) static unsigned menu_pasta(void)
{
    unsigned n = menu_nivel();

    return n == 0 || (n != FORA && MENU_EDITANDO != 1);
}

struct menu_b {
    u8 numero, cursor, editando, editor, nivel, pasta, lista;
};

#define TOPO_MENU   56
#define TOPO_EDITOR (TOPO_MENU + 21)
#define LIGADO      0x01        /* no fim da opcao: ela esta ligada (ACTIVE e CHANNELS dos BANKS, bancos.c) - sai em ambar */

/* O editor de nome: tipo 7 editando (o motor de menus vai para 0x01E48DAC em vez do titulo e das
 * linhas). Desde a v38 tambem na tela B (os ganchos dele estao no tela.c). */
static unsigned menu_editor(void)
{
    return MENU_TIPO == 7 && MENU_EDITANDO == 1;
}

/* O titulo e as linhas ficam na RAM e sao lidos na hora de desenhar, para nao pesarem na pilha. O
 * nome (tipo 7) tem uma linha so e o motor nao mexe no cursor dele: e sempre a linha 0. */
static void le_menu(struct menu_b *m)
{
    unsigned tipo = MENU_TIPO;

    m->numero = MENU_NUMERO;
    m->cursor = tipo == 7 ? 0 : tipo == 8 ? 3 : MENU_CURSOR;    /* o VERSION aberto e so leitura (v55) */
    m->editando = MENU_EDITANDO == 1 && tipo != 8;
    m->editor = menu_editor();
    m->nivel = menu_nivel();
    m->pasta = menu_pasta();
    m->lista = na_lista_aberta();
}

/* A letra do menu (v56), um pouco maior que a media para ler melhor: as colunas do medio, a linha do
 * meio tambem com 2 px (linha_janela, tela.c: 10 de altura) e um px a mais entre as letras. O que nao
 * couber em largura_max sai no medio - os nomes mais compridos, como o NOISE REDUCTION. */
#define ALTURA_MENU 10

/* A largura no tamanho do menu. Separada (v156): a conta, dentro do texto_menu, levava o quadro dele de 28 a 40 B,
 * embaixo da letra, no caminho mais fundo da interface (o menu de pastas). */
SEPARADA static unsigned largura_janela(const char *t)
{
    unsigned l = 0;

    for (; *t; t++)
        l += avanco(fonte_b_letra[indice((u8)*t)], MEDIA) + 1;
    return l;
}

static void texto_menu(unsigned x, unsigned y, const char *s, unsigned largura_max, unsigned cor)
{
    if (largura_janela(s) > largura_max + 2) {
        texto_medio(x, y + 1, s, largura_max, cor);
        return;
    }
    while (*s)
        x += letra_media(x, y, (u8)*s++, cor, linha_janela) + 1;
}

/* Quantas letras do comeco de s cabem nos 140 px do cartao, no tamanho e. */
__attribute__((section(".mortos32.tela.text"), noinline)) static unsigned cabem(const char *s, unsigned e)
{
    unsigned k = 0, l = 0;

    while (s[k] && (l += avanco(fonte_b_letra[indice((u8)s[k])], e)) <= 141)
        k++;
    return k;
}

/* O texto do editor num cartao de borda verde, em 2x se couber (no medio, senao), com o cursor ambar
 * no fim e quantos caracteres de quantos. As mensagens do Morse e do APRS (v65) vao a 37: o que nao
 * cabe numa linha do medio sai em duas, no medio ou, se nem assim couber, no pequeno. */
SEPARADA static void editor_cena(void)
{
    unsigned n = DIGITADOS, i, e, w, k, y = TOPO_EDITOR;
    char s[38];

    for (i = 0; i < n && i < sizeof s - 1; i++)
        s[i] = RAM(u8, DIGITOS + i);
    s[i] = 0;
    pinta(3, y, 157, y + 34, COR_VERDE);
    pinta(4, y + 1, 156, y + 33, COR_CARTAO);
    e = largura(s, 2) + 14 <= 144 ? 2 : MEDIA;
    k = cabem(s, MEDIA);
    if (!s[k]) {
        w = largura(s, e) + (s[0] ? e ? 2 : 1 : 0);
        texto(10, e ? y + 10 : y + 12, s, e, COR_BRANCO);
        pinta(10 + w, e ? y + 25 : y + 23, 10 + w + (e ? 10 : 6), e ? y + 27 : y + 25, COR_TEXTO_AMBAR);
    } else {
        e = s[k + cabem(s + k, MEDIA)] ? 1 : MEDIA;
        k = cabem(s, e);
        texto(10, y + 18, s + k, e, COR_BRANCO);
        w = largura(s + k, e) + (e ? 2 : 1);
        s[k] = 0;
        texto(10, y + 4, s, e, COR_BRANCO);
        pinta(10 + w, y + 28, 10 + w + (e ? 5 : 6), y + 30, COR_TEXTO_AMBAR);
    }
    numero(junta(numero(s, n, 1), "/"), EDITOR_MAX, 1);
    texto(156 - largura(s, 1), y + 38, s, 1, COR_CINZA);
}

static const char *const modos_editor[2] = {"ABC", "123"};

/* A caixa da tela MESSAGES (v112): o editor de nome do menu, do lugar do item aberto para baixo, numa
 * borda ambar e com o titulo dela (menu_cena). Em cima fica a tela do RX, que o LCD guarda (tela.c,
 * telas_faixa). */
#define CAIXA_Y0    TOPO_MENU

/* A lista sem lista (v140): o aviso, pelo VALOR (mensagem.c), ou a pergunta do DELETE com a linha do cursor, que o motor montou.
 * Na letra media: o texto_menu passa 8 B do limite da pilha da interface. */
#ifndef PREVIA
__attribute__((section(".reserva.tela")))
#endif
SEPARADA static void aviso_cena(void)
{
    static const char *const avisos[6] = {"SAVE CHANNEL FIRST", "NO SAVED CHANNELS", "MEMORY FULL", "VFO ONLY",
                                          "BANK EMPTY", "NO SAVED MEMORIES"};   /* v174: o 965, o do radio */
    unsigned y = TOPO_MENU + 22, a = RAM(u16, 0x00014BFC);
    char s[28];

    pinta(3, y, 157, y + 34, COR_VERDE);
    pinta(4, y + 1, 156, y + 33, COR_CARTAO);
    if (a >= 960) {
        texto_medio(10, y + 13, avisos[a >= 976 ? 4 : a - 960], 142, COR_BRANCO);
        if (a == 960)
            texto(156 - largura("OK SAVE  EXIT BACK", 1), y + 38, "OK SAVE  EXIT BACK", 1, COR_CINZA);
        return;
    }
    texto_medio(10, y + 5, "DELETE?", 142, COR_TEXTO_AMBAR);
    copia_ram(s, MENU_LINHAS + MENU_CURSOR * 27, 27);
    texto_medio(10, y + 20, s[0] == ' ' || s[0] == 2 ? s + 2 : s, 142, COR_BRANCO);
    texto(156 - largura("OK YES  EXIT NO", 1), y + 38, "OK YES  EXIT NO", 1, COR_CINZA);
}

/* O item aberto: o titulo e as tres linhas do menu, na letra do menu, ou o editor de nome (a barra e o
 * resumo sao desenhados pela cena_telas, ao lado). */
extern const char titulo_aprs_ind[];   /* mensagem.c: "CALLSIGN" (v182: o mesmo texto) */

SEPARADA static void menu_cena(const struct menu_b *m)
{
    unsigned r, x = 4, x1 = 154;
    char s[28];

    /* cabecalho: o numero numa etiqueta verde e o titulo; no editor, o modo numa etiqueta ambar.
     * Dentro de um grupo, a pasta dele em ambar e "grupo-item", contando de 1 (v53), e no menu do
     * radio a pasta e o item (v56); nos menus rapidos, o numero de fabrica, de 0 - e o que o digito
     * deles alcanca. */
    if (NA_JANELA(TOPO_MENU, TOPO_MENU + 18)) {
        if (m->editor && EDITOR_MODO - 1u < 2)
            x1 = etiqueta(156, TOPO_MENU + 3, modos_editor[EDITOR_MODO - 1], COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 1) - 3;
        if (CAIXA_APRS) {                  /* a caixa da tela MESSAGES (v112): o titulo dela, sem o numero */
            /* v138: sem indicativo, o # abre antes o CALLSIGN (o item 0 da pasta APRS) */
            junta(s, TELA_APRS & 16 ? "SEND" : CAIXA_APRS != 1 ? "TO" : MENU_NUMERO ? "MESSAGE TO SEND" : titulo_aprs_ind);
        } else {
            if (m->nivel == FORA)
                numero(s, m->numero, 2);
            else {
                x = texto(4, TOPO_MENU + 5, icone_grupo(m->nivel >= RADIO ? FORA : m->nivel - 1u, s), 1,
                          COR_TEXTO_AMBAR) + 2;
                numero(m->nivel >= RADIO ? s : junta(numero(s, m->nivel, 1), "-"), m->numero + 1, 1);
            }
            x = etiqueta(x, TOPO_MENU + 3, s, COR_CHIP_RX, COR_TEXTO_RX, 0);
            copia_ram(s, MENU_TITULO, 26);
        }
        texto_menu(x + 2, TOPO_MENU + 4, s, x1 - x - 2, COR_BRANCO);
        pinta(0, TOPO_MENU + 17, 160, TOPO_MENU + 18, COR_LINHA);
    }
    if (m->editor) {
        if (NA_JANELA(TOPO_MENU + 18, 128))
            editor_cena();
        return;
    }
    if (m->lista && MENU_TIPO == 8) {
        if (NA_JANELA(TOPO_MENU + 22, TOPO_MENU + 70))
            aviso_cena();
        return;
    }
    /* as tres linhas: a do cursor num cartao (borda verde editando), o valor gravado com o ponto, a
     * opcao ligada em verde; nas listas de canais (v140), sem o ponto, e a mesma letra com nome curto ou longo */
    for (r = 0; r < 3; r++) {
        unsigned y = TOPO_MENU + 19 + r * 18, cor = COR_CINZA, salvo, p, n;

        if (!NA_JANELA(y, y + 17))
            continue;
        n = copia_ram(s, MENU_LINHAS + r * 27, 27);
        salvo = n >= 2 && s[0] == 2 && s[1] == 0x10;
        p = salvo || (n >= 2 && s[0] == ' ' && s[1] == ' ') ? 2 : 0;
        if (n <= p)
            continue;
        if (r == m->cursor) {
            pinta(3, y, 157, y + 17, m->editando ? COR_VERDE : COR_LINHA);
            pinta(4, y + 1, 156, y + 16, COR_CARTAO);
            cor = COR_BRANCO;
        }
        if (s[n - 1] == LIGADO) {
            s[n - 1] = 0;
            cor = COR_TEXTO_AMBAR;
        }
        if (salvo && !m->lista) {
            pinta(9, y + 6, 14, y + 11, COR_VERDE);
            pinta(10, y + 5, 13, y + 12, COR_VERDE);
            pinta(8, y + 7, 15, y + 10, COR_VERDE);
        }
        if (m->lista && lista_item() != 2)
            texto_medio(8, y + 5, s + p, 138, cor);
        else
            texto_menu(m->lista ? 8 : 20, y + 4, s + p, 126, cor);
        if (r == m->cursor && m->editando)
            texto(148, y + 5, ICONE_SETAS, 1, COR_VERDE);
    }
}

/* O valor do item do cursor, das linhas que o motor acabou de montar (0x01E487BC; o titulo, cujo envio
 * desenha a janela, sai depois delas, 0x01E48E82): a marcada como gravada (02 10) ou, sem marca (o
 * nome, o OFFSET, o VERSION e o BFO), a primeira, sem os dois espacos. Sem o LIGADO do fim (o BANK
 * ligado), e ate VALOR_MAX letras, mais do que cabe na linha do "L" (o maior, HARDWARE:V01T32, tem 15).
 * Devolve o tamanho. */
#define VALOR_MAX 19

static unsigned valor_do_cursor(char *s)
{
    unsigned r, a = MENU_LINHAS, n;

    for (r = 0; r < 3; r++)
        if (RAM(u8, MENU_LINHAS + r * 27) == 2 && RAM(u8, MENU_LINHAS + r * 27 + 1) == 0x10) {
            a = MENU_LINHAS + r * 27 + 2;
            break;
        }
    if (a == MENU_LINHAS && RAM(u8, a) == ' ' && RAM(u8, a + 1) == ' ')
        a += 2;
    n = copia_ram(s, a, VALOR_MAX);
    if (n && s[n - 1] == LIGADO)
        s[--n] = 0;
    return n;
}

/* Triangulo de 5 px de largura e 3 de altura, com a ponta para cima ou para baixo, a partir de (x, y). */
static void triangulo(unsigned x, unsigned y, unsigned para_baixo, unsigned cor)
{
    unsigned i;

    for (i = 0; i < 3; i++)
        pinta(x + 2 - i, y + (para_baixo ? 2 - i : i), x + 3 + i, y + (para_baixo ? 3 - i : i + 1), cor);
}

/* A janela de pasta, de baixo da barra ao fim, no lugar do resumo e das linhas: os grupos (v53), os
 * itens de um grupo (v55) e o menu do radio (v56). Na barra de titulo a pasta, o numero e o nome do
 * grupo (no radio, "RADIO" e a banda); no corpo, os itens numerados como ficam abertos; embaixo, nos
 * grupos, um ponto por grupo com o deste aceso, e as setas. Escolhendo o grupo, a barra de titulo fica
 * acesa, com o "OK" que o abre, e o corpo mostra os itens dele. Escolhendo o item, a barra apaga e o
 * item do cursor fica num cartao, com a seta do OK e o valor dele embaixo, num "L" verde que o cursor
 * nao seleciona (os itens de acao nao tem). Se nao couber, a lista rola para o cursor e o valor ficarem
 * a vista, com as setas do que ficou escondido e, entre elas, o risco com a barra da posicao, mais
 * grossa que ele. Ambar e a cor de grupo; verde, a de item. */
/* As bandas do radio (0x01E603FC) e a de agora: 0x01E44FB0 trata banda > 4 como FM. Para o titulo
 * do menu do radio (v56) e para o radio_texto, mais abaixo. */
static const char *const bandas_radio[5] = {"FM", "AM", "LSB", "USB", "CW"};

__attribute__((section(".mortos30.tela.text"), noinline)) static unsigned radio_banda(void)   /* v178: fora do .livre */
{
    unsigned b = RADIO_BANDA;

    return b > 4 ? 0 : b;
}

/* v176: a tabela da pasta g do menu do radio e quantos itens ela tem: 0, os ajustes da banda (a tabela de FM e AM ou a
 * de SSB, como a entrada de fabrica escolhe, 0x01E49032); 1, a CH MEMORY. */
__attribute__((section(".mortos35.tela.text"), noinline)) static u32 radio_pasta(unsigned g, unsigned *n)
{
    if (g) {
        *n = 3;
        return RADIO_TAB_MEMORIAS;
    }
    *n = CONTA_RADIO();
    return RADIO_BANDA <= 1 ? RADIO_TAB_AJUSTES : RADIO_TAB_AJUSTES_SSB;
}

#define JANELA_Y      (ALTURA_ESTADO + 2)
#define JANELA_CORPO  (JANELA_Y + 19)
#define JANELA_FIM    126
#define JANELA_PASSO  13                   /* a letra do menu (10 de altura) e 3 px entre as linhas (v207: eram 2) */
#define JANELA_LINHAS 6
#define ROLA_X        151                  /* a barra de rolagem: [151, 154) */

SEPARADA static void pasta_cena(const struct menu_b *m)
{
    unsigned radio = m->nivel >= RADIO_PASTAS, escolhendo = m->nivel != 0 && m->nivel != RADIO_PASTAS;
    unsigned cursor = escolhendo ? m->numero : FORA, total = radio ? 2 : MENU_GRUPOS;
    unsigned g = radio && escolhendo ? m->nivel == RADIO_MEM : escolhendo ? m->nivel - 1u : m->numero;
    unsigned n, valor = 0, linhas, inicio = 0, k, i, x, y;
    char s[12], v[VALOR_MAX + 1];           /* s: numeros, "RADIO " e a banda */
    const char *modo = 0;                   /* v141: no "L" do que so vale num modo, qual */
    u32 t;

    if (escolhendo) {
        t = MENU_TABELA;
        n = MENU_CONTA;
    } else if (radio)
        t = radio_pasta(g, &n);             /* v176: as duas pastas do radio, como os grupos */
    else {
        t = MENU_BASE + menu_inicio(g) * TAM_ITEM;
        n = MENU_ITENS(g);
    }
    /* sem "L": as acoes (na CH MEMORY do radio, o DELETE e o SAVE; o NAME mostra a memoria em uso, como o CH NAME) */
    if (escolhendo && (radio ? m->nivel == RADIO || cursor == 0
                             : !(MENU_MARCAS((t - MENU_BASE) / TAM_ITEM + cursor) & MARCA_SEM_VALOR)))
        valor = valor_do_cursor(v) != 0;
    if (valor && !radio) {
        k = MENU_MARCAS((t - MENU_BASE) / TAM_ITEM + cursor);
        modo = k & MARCA_VFO && em_canal() ? "VFO" : k & MARCA_CANAL && !em_canal() ? "CHANNEL" : 0;
    }
    linhas = n + valor;
    if (escolhendo && linhas > JANELA_LINHAS && cursor + valor >= JANELA_LINHAS)
        inicio = cursor + valor - (JANELA_LINHAS - 1);    /* escolhendo o grupo, do comeco (v57) */

    pinta(3, JANELA_Y, 157, JANELA_FIM, COR_TEXTO_AMBAR);
    pinta(4, JANELA_Y + 1, 156, JANELA_CORPO - 1, escolhendo ? COR_ESTADO : COR_CHIP_AMBAR);
    pinta(4, JANELA_CORPO, 156, JANELA_FIM - 1, COR_ESTADO);
    texto(8, JANELA_Y + 3, icone_grupo(radio ? FORA : g, s), 2, COR_TEXTO_AMBAR);
    if (radio) {                            /* "RADIO" e a banda, ou "CH MEMORY" */
        junta(junta(s, "RADIO "), bandas_radio[radio_banda()]);
        texto_menu(27, JANELA_Y + 4, g ? item_nome(RADIO_TAB_PASTAS, 1, s) : s, 100, escolhendo ? COR_CINZA : COR_BRANCO);
    } else {
        numero(s, g + 1, 1);
        x = texto(27, JANELA_Y + 5, s, MEDIA, COR_TEXTO_AMBAR) + 5;
        texto_menu(x, JANELA_Y + 4, item_nome(MENU_BASE, g, s), 130 - x, escolhendo ? COR_CINZA : COR_BRANCO);
    }
    if (!escolhendo) {
        x = texto(136, JANELA_Y + 6, "OK", 1, COR_TEXTO) + 1;
        texto(x, JANELA_Y + 6, ICONE_SETA, 1, COR_TEXTO_AMBAR);
    }

    /* as linhas a vista: os itens e, logo depois do item do cursor, o valor dele */
    for (k = 0, y = JANELA_CORPO + 3; k < JANELA_LINHAS && inicio + k < linhas; k++, y += JANELA_PASSO) {
        unsigned l = inicio + k;

        /* o cartao do cursor cobre tambem a linha do valor: a faixa de 32 linhas que so pega essa parte
         * dele tambem o pinta (v58; ate a v57 o 3o item, y 63..87, perdia o que passa de y 80) */
        if (!NA_JANELA(y - 2, y + JANELA_PASSO * (1 + (valor && l == cursor))))
            continue;
        if (valor && l == cursor + 1) {           /* o "L": o valor, que o cursor nao seleciona */
            pinta(13, y - 2, 14, y + 5, COR_VERDE);
            pinta(13, y + 5, 18, y + 6, COR_VERDE);
            texto_menu(21, y, modo ? modo : v, 138 - 21, COR_VERDE);
            continue;
        }
        i = l - (valor && l > cursor);
        if (i == cursor) {
            pinta(5, y - 1, 148, y + ALTURA_MENU + 1 + valor * JANELA_PASSO, COR_CHIP_AMBAR);
            texto(141, y + 2, ICONE_SETA, 1, COR_TEXTO_AMBAR);
        }
        numero(s, i + 1, 1);
        texto(9, y + 2, s, 1, COR_TEXTO_AMBAR);
        texto_menu(20, y, item_nome(t, i, s), 138 - 20, i == cursor || !escolhendo ? COR_BRANCO : COR_TEXTO);
    }

    /* a rolagem: as setas do que ficou escondido e, entre elas, o risco com a barra da posicao */
    if (linhas > JANELA_LINHAS) {
        unsigned topo = JANELA_CORPO + 7, altura = JANELA_LINHAS * JANELA_PASSO - 13;

        if (inicio > 0)
            triangulo(ROLA_X - 1, JANELA_CORPO + 2, 0, COR_TEXTO_AMBAR);
        if (inicio + JANELA_LINHAS < linhas)
            triangulo(ROLA_X - 1, topo + altura + 2, 1, COR_TEXTO_AMBAR);
        pinta(ROLA_X + 1, topo, ROLA_X + 2, topo + altura, COR_SEG_FUNDO);
        k = altura * JANELA_LINHAS / linhas;
        y = topo + (altura - k) * inicio / (linhas - JANELA_LINHAS);
        pinta(ROLA_X, y, ROLA_X + 3, y + k, COR_TEXTO_AMBAR);
    }

    x = 72 - (total * 6 - 3) / 2;              /* v206: de 6 em 6 (eram 7): as 20 pastas cabem antes das setas */
    for (i = 0; i < total; i++, x += 6)
        pinta(x, JANELA_FIM - 7, x + 3, JANELA_FIM - 4, i == g ? COR_TEXTO_AMBAR : COR_SEG_FUNDO);
    texto(140, JANELA_FIM - 9, ICONE_SETAS, 1, COR_CINZA);
}

/* ---------- scan QT ---------- */

#define TOPO_ESTADO_QT (TOPO_MENU + 40)    /* a faixa do estado: so os ganchos da 0x01E45A82 e da 0x01E45BD2 a desenham */
#define MORTO39 __attribute__((section(".mortos39.tela.text"), noinline))   /* v186: no corpo da 0x01E45BD2 */

/* Os algarismos de v na base, de tras para a frente a partir de p, pelo menos n. */
MORTO39 static char *digitos(char *p, u32 v, unsigned base, int n)
{
    do {
        unsigned c = v % base;

        *--p = c + (c > 9 ? 'A' - 10 : '0');
        v /= base;
    } while (--n > 0 || v);
    return p;
}

/* O tom que o scan QT achou (v186), como a rotina de fabrica 0x01E45BD2 o escrevia, sem os espacos dela: a variante 2
 * e nenhum ("NONE"), a 3 o CTCSS (em decimos de Hz), a 4 o DCS fora da tabela (a palavra crua, em hexadecimal) e a 5
 * o DCS do codigo (em octal, "D023N"). Montado de tras para a frente, do fim de s (16 B, como o buffer da de fabrica:
 * cabe qualquer u32, ate em octal com o D e o N). */
MORTO39 static const char *tom_qt(char *s, unsigned variante, u32 tom)
{
    char *p = s + 15;

    *p = 0;
    if (variante == 2)
        return "NONE";
    if (variante == 3) {
        p = digitos(p, tom % 10, 10, 1);
        *--p = '.';
        return digitos(p, tom / 10, 10, 1);
    }
    if (variante == 4)
        return digitos(p, tom, 16, 1);
    *--p = 'N';
    p = digitos(p, tom, 8, 3);
    *--p = 'D';
    return p;
}

/* O cartao do estado, centrado: em verde (rx, o SCANNING) ou em ambar (o STOP e, desde a v186, o tom achado, como no
 * UV-17L). */
SEPARADA static void scanqt_estado(const char *estado, unsigned rx)
{
    unsigned l = largura(estado, 2) + 16;

    pinta(80 - l / 2, TOPO_ESTADO_QT + 4, 80 + l / 2, TOPO_ESTADO_QT + 24, rx ? COR_CHIP_RX : COR_CHIP_AMBAR);
    texto(80 - l / 2 + 8, TOPO_ESTADO_QT + 7, estado, 2, rx ? COR_TEXTO_RX : COR_TEXTO_AMBAR);
}

SEPARADA static void scanqt_cena(unsigned rodando)
{
    __attribute__((section(".mortos39.tela.rodata"))) static const char titulo[] = "SCAN QT", busca[] = "CTCSS / DCS";

    texto(80 - largura(titulo, 2) / 2, TOPO_MENU + 12, titulo, 2, COR_VERDE);
    texto(80 - largura(busca, 1) / 2, TOPO_MENU + 30, busca, 1, COR_CINZA);
    scanqt_estado(rodando ? "SCANNING" : "STOP", rodando);
}

/* 0x01E45BD2(tipo, tom, do_codigo), o tom que o scan QT achou: tipo 0 nenhum, 1 CTCSS e 2 DCS, este do codigo com
 * do_codigo == 1 e senao a palavra crua. Trocada inteira na v186 (montar.py, RADIO_B_FUNCOES): a de fabrica limpava e
 * escrevia em branco a linha do estado da tela antiga (y 95 a 110), por cima do cartao do SCANNING, que sobrava pela
 * metade. Agora o tom vai no cartao do estado, so na faixa dele. Como ela, so desenha e nao devolve nada
 * (docs/engenharia-reversa.md, secao 49). Os tres chamadores passam (0, x, 0), (1, tom, 0) e (2, tom, 0 ou 1), e a
 * soma da a variante do tom_qt. O tom vem so do parametro (o 0x148D4 o guarda, mas a RAM nao diz se e CTCSS ou DCS),
 * entao o retrato do controle remoto nao o leva: o PC mostra o STOP. Aqui, e nao no tela.c, para a previa a chamar. */
void b_scanqt_tom(u32 tipo, u32 tom, u32 do_codigo)
{
    char s[16];

    if (MODO_TELA != 17)
        return;
    janela_b(0, 160, TOPO_ESTADO_QT, 128, COR_FUNDO);
    scanqt_estado(tom_qt(s, 2 + tipo + do_codigo, tom), 0);
    ENVIA();
}

/* ---------- radio (receptor de FM, AM e SSB) ---------- */

/* Cada texto do radio, montado na hora de desenhar, num buffer so (16 B). */
#define R_BANDA    0
#define R_FAIXA    1
#define R_FREQ     2
#define R_UNIDADE  3
#define R_MEMORIA  4
#define R_NOME     5
#define R_SINAL    6
#define R_DIGITADA 7
#define R_AJUSTE   8     /* + 0 STEP, 1 BW, 2 LNA, 3 BFO */

/* O que a faixa da frequencia mostra: a frequencia, o que se digita (0x01E49078) ou a busca. */
#define RADIO_NORMAL    0
#define RADIO_DIGITANDO 1
#define RADIO_BUSCANDO  2

SEPARADA static void radio_texto(char *s, unsigned qual)
{
    static const char *const faixas[4] = {"LW", "MW", "SW", "USW"};
    static const char *const passos[6] = {"1K", "5K", "10K", "100K", "500K", "1M"};
    static const char *const larguras[6] = {"0.5K", "1.0K", "1.2K", "2.2K", "3.0K", "4.0K"};
    unsigned banda = radio_banda(), f = RADIO_FREQ, v;

    s[0] = 0;
    switch (qual) {
    case R_BANDA:
        junta(s, bandas_radio[banda]);
        break;
    case R_FAIXA:                            /* a faixa do AM; no SSB, SW */
        if (banda == 1)
            junta(s, faixas[RADIO_FAIXA_AM > 3 ? 0 : RADIO_FAIXA_AM]);
        else if (banda >= 2)
            junta(s, "SW");
        break;
    case R_FREQ:                             /* 0x01E449BA: FM "%03d.%02d"; as outras em kHz abaixo de 1000 */
        if (banda == 0) {
            s = numero(s, f / 100, 1);
            *s++ = '.';
            numero(s, f % 100, 2);
        } else if (f < 1000)
            numero(s, f, 1);
        else {
            s = numero(s, f / 1000, 1);
            *s++ = '.';
            numero(s, f % 1000, 3);
        }
        break;
    case R_UNIDADE:
        junta(s, banda != 0 && f < 1000 ? "KHZ" : "MHZ");
        break;
    case R_DIGITADA: {                       /* 0x01E49078: a mascara, com os zeros que ela poe na
                                              * frente pelo b[0x14A36], e os digitos de 0x14A3A */
        char d[8];

        for (v = 0; v < DIGITADOS && v < sizeof d - 1; v++)
            d[v] = RAM(u8, DIGITOS + v);
        d[v] = 0;
        v = DIGITA_MODO;
        digitados(s, banda == 0 ? v == 3 ? "0--.--" : "---.--" : v == 3 ? "00---" : v == 4 ? "0----" : "-----", d);
        break;
    }
    case R_MEMORIA:                          /* 0x01E449BA: "%03d" da memoria + 1, so nas memorias */
        if (RADIO_MEMORIAS == 1)
            numero(junta(s, "M"), RADIO_MEMORIA + 1, 3);
        break;
    case R_NOME:                             /* 0x01E44B28: 14 B no chip de dados, so nas memorias */
        if (RADIO_MEMORIAS == 1) {
            unsigned n;

            LE_FLASH((banda == 1 ? 0xC110u : banda == 0 ? 0xC010u : 0xC210u) + RADIO_MEMORIA * 16, s, 14);
            for (n = 0; n < 13 && s[n] != 0 && (u8)s[n] != 0xFF; n++)
                ;
            s[n] = 0;
        }
        break;
    case R_SINAL:                            /* 0x01E45198: abaixo de 60 "S" e o nivel; acima "+" e o excesso */
        v = RADIO_SINAL / 6;
        if (RADIO_SINAL < 60) {
            s[0] = 'S';
            numero(s + 1, v, 1);
        } else {
            s[0] = '+';
            numero(s + 1, v - 9 > 9 ? 9 : v - 9, 1);
            junta(s + 2, "0");
        }
        break;
    case R_AJUSTE + 0:                       /* 0x01E44C68: o passo */
        junta(s, banda == 0 ? "100K" : banda == 1 ? passos[RADIO_PASSO_AM & 3] : passos[RADIO_PASSO_SSB % 6]);
        break;
    case R_AJUSTE + 1:                       /* a largura */
        junta(s, banda == 0 ? "100K" : banda == 1 ? "10K" : larguras[RADIO_LARGURA % 6]);
        break;
    case R_AJUSTE + 2:                       /* o LNA: 0 AGC, senao o valor - 1, negativo acima de 1 */
        v = RADIO_LNA;
        if (v == 0)
            junta(s, "AGC");
        else {
            if (v > 1)
                *s++ = '-';
            numero(s, v - 1, 1);
        }
        break;
    case R_AJUSTE + 3:                       /* o BFO so no SSB, com sinal: a de fabrica faz "%06d" e
                                              * troca o 1o caractere pelo sinal (0x01E44F12..0x01E44F30);
                                              * aqui sem os zeros na frente, para caber na casa */
        if (banda < 2)
            junta(s, "-");
        else {
            int b = (short)RADIO_BFO;

            *s = b < 0 ? '-' : '+';
            numero(s + 1, b < 0 ? (unsigned)-b : (unsigned)b, 1);
        }
        break;
    }
}

/* O radio, sem a barra (a cena_telas a desenha ao lado), so as partes que a janela cruza - o nome,
 * que vem do chip de dados, so e lido quando a faixa dele e desenhada. item: o ajuste em edicao,
 * 0 = a frequencia; mostra: RADIO_NORMAL, RADIO_DIGITANDO ou RADIO_BUSCANDO. */
/* v182: os nomes dos ajustes no menu do radio (tela.c), um so */
extern const char radio_nome_step[], radio_nome_bw[], radio_nome_lna[], radio_nome_bfo[], radio_nome_radio[];

SEPARADA static void radio_cena(unsigned item, unsigned mostra)
{
    static const char *const rotulo[4] = {radio_nome_step, radio_nome_bw, radio_nome_lna, radio_nome_bfo};
    char s[16];
    unsigned i, l, e3, nivel = RADIO_SINAL / 6;

    /* sinal: 9 degraus e o S */
    if (NA_JANELA(16, 36)) {
        for (i = 0; i < 9; i++)
            pinta(8 + i * 11, 22 + (8 - i), (MEDIDOR_CHEIO ? 19 : 17) + i * 11, 31,
                  i >= nivel ? COR_SEG_FUNDO : i < 5 ? COR_MED_VERDE : i < 7 ? COR_MED_AMARELO : COR_MED_VERMELHO);
        radio_texto(s, R_SINAL);
        etiqueta(152, 21, s, COR_CHIP_RX, COR_TEXTO_RX, 1);
    }
    /* a banda e a faixa numa coluna a esquerda; a frequencia (ou o que se digita) alinhada a direita,
     * em 3x se couber, a seta da edicao antes dela e a unidade depois; buscando, "SEEK..." em ambar */
    if (NA_JANELA(36, 68)) {
        radio_texto(s, R_BANDA);
        etiqueta(6, 41, s, COR_CHIP_RX, COR_TEXTO_RX, 0);
        radio_texto(s, R_FAIXA);
        if (s[0])
            etiqueta(6, 54, s, COR_CHIP_CANAL, COR_TEXTO, 0);
        if (mostra == RADIO_BUSCANDO)
            texto(138 - largura("SEEK...", 2), 45, "SEEK...", 2, COR_TEXTO_AMBAR);
        else {
            radio_texto(s, mostra == RADIO_DIGITANDO ? R_DIGITADA : R_FREQ);
            e3 = largura(s, 3) <= 96 ? 3 : 2;
            l = largura(s, e3);
            texto(138 - l, e3 == 3 ? 38 : 45, s, e3, COR_FREQ);
            if (item == 0)
                texto(138 - l - 8, 45, ICONE_SETA, 1, COR_TEXTO_AMBAR);
            if (mostra == RADIO_DIGITANDO)    /* a de fabrica digita sempre em MHz no FM e em kHz no resto */
                junta(s, radio_banda() == 0 ? "MHZ" : "KHZ");
            else
                radio_texto(s, R_UNIDADE);
            texto(140, 52, s, 1, COR_CINZA);
        }
    }
    /* o nome da memoria num cartao, com o numero dela numa etiqueta: em 2x, no medio ou em 1x, o
     * maior que couber. Fora das memorias (v177), a etiqueta VFO e "FREQUENCY MODE", como o VFO da tela
     * principal; ate a v176, "NO STATION NAME" sem etiqueta, que parecia uma estacao sem nome */
    if (NA_JANELA(68, 88)) {
        unsigned x0, c = COR_CINZA, e;

        pinta(3, 68, 157, 86, COR_VERDE);
        pinta(4, 69, 156, 85, COR_CARTAO);
        radio_texto(s, R_MEMORIA);
        x0 = etiqueta(8, 72, s[0] ? s : "VFO", COR_CHIP_RX, COR_TEXTO_RX, 0);
        radio_texto(s, R_NOME);
        if (s[0])
            c = COR_BRANCO;
        else
            junta(s, RADIO_MEMORIAS == 1 ? "NO NAME" : "FREQUENCY MODE");
        l = 156 - x0 - 4;
        e = largura(s, 2) <= l ? 2 : largura(s, MEDIA) <= l ? MEDIA : 1;
        texto(x0 + (156 - x0 - largura(s, e)) / 2, e == 2 ? 70 : e == MEDIA ? 73 : 74, s, e, c);
    }
    /* a fileira de ajustes: rotulo e valor, o em edicao em ambar */
    if (NA_JANELA(88, 128))
        for (i = 0; i < 4; i++) {
            unsigned x0 = 3 + i * 39, edit = item == i + 1;

            pinta(x0, 90, x0 + 37, 125, edit ? COR_TEXTO_AMBAR : COR_LINHA);
            pinta(x0 + 1, 91, x0 + 36, 124, edit ? COR_CHIP_AMBAR : COR_CARTAO);
            texto(x0 + 19 - largura(rotulo[i], 1) / 2, 95, rotulo[i], 1, edit ? COR_TEXTO_AMBAR : COR_CINZA);
            radio_texto(s, R_AJUSTE + i);
            texto(x0 + 19 - largura(s, 1) / 2, 110, s, 1, edit ? COR_TEXTO_AMBAR : COR_BRANCO);
        }
}

/* ---------- os ajustes do radio, antes de o chip iniciar (v40) ----------
 * O firmware manda ao chip a largura, o BFO e o LNA guardados na memoria do radio sem conferir - so a
 * frequencia do SSB e corrigida (0x01E3DB74) -, e um BW fora de 0..5 o faz ler alem da tabela de
 * filtros (0x01E3D916). Um estado assim travou o radio na entrada em SSB ate a v39 (o valor exato nao
 * ficou provado: o uso em SSB na v25 regravou tudo antes que desse para ler). Aqui cada um volta ao
 * padrao quando sai dos limites que os setters de fabrica usam (0x01E44C68: passo do AM ate 3 e do SSB
 * ate 5, BW ate 5, LNA ate 36, BFO de -32760 a 27240), e cada indice de memoria volta a 0 fora das 15
 * (o maximo do item MEMCH). Valor valido nao muda. */
#define RADIO_MEM_FM     RAM(u8, 0x000129F8)    /* b[0x129D8 + 32], 0x01E4923A: a memoria do FM */
#define RADIO_MEM_AM     RAM(u8, 0x00012A1A)    /* b[0x129D8 + 66], 0x01E491A8 */
#define RADIO_LNA_AM     RAM(u8, 0x00012A1C)    /* b[0x129D8 + 68], 0x01E3DA6A */
#define RADIO_BFO_VFO    RAM(u16, 0x00012A20)   /* h[0x129D8 + 68 + 4], 0x01E3DB42/0x01E3DB4E: o do VFO no SSB */
#define RADIO_SSB_MEMS   0x00012A22u            /* 0x129D8 + 74 (0x01E3DB12): 15 de 5 B, freq (2), BW, BFO (2) */
#define RADIO_MEM_SSB    RAM(u8, 0x00012A6D)    /* b[0x129D8 + 149], 0x01E491C8 */
#define RADIO_LNA_SSB    RAM(u8, 0x00012A70)    /* b[0x129D8 + 152], 0x01E3DCCE */
#define MEMORIAS_RADIO   15

#ifndef PREVIA
/* O BFO que o setter de fabrica aceita: (u16)(v + 0x7FF8) <= 60000 (0x01E44ED6). */
static unsigned bfo_vale(unsigned v)
{
    return (u16)(v + 0x7FF8) <= 60000;
}

static void confere_radio(void)
{
    unsigned i;

    if (RADIO_BANDA > 4)
        RADIO_BANDA = 0;
    if (RADIO_FAIXA_AM > 3)
        RADIO_FAIXA_AM = 0;
    if (RADIO_MEMORIAS > 1)
        RADIO_MEMORIAS = 0;
    if (RADIO_MEM_FM >= MEMORIAS_RADIO)
        RADIO_MEM_FM = 0;
    if (RADIO_MEM_AM >= MEMORIAS_RADIO)
        RADIO_MEM_AM = 0;
    if (RADIO_MEM_SSB >= MEMORIAS_RADIO)
        RADIO_MEM_SSB = 0;
    if (RADIO_PASSO_AM > 3)
        RADIO_PASSO_AM = 0;
    if (RADIO_PASSO_SSB > 5)
        RADIO_PASSO_SSB = 0;
    if (RADIO_LNA_AM > 36)
        RADIO_LNA_AM = 0;
    if (RADIO_LNA_SSB > 36)
        RADIO_LNA_SSB = 0;
    if (!bfo_vale(RADIO_BFO_VFO))
        RADIO_BFO_VFO = 0;
    for (i = 0; i < MEMORIAS_RADIO; i++) {
        u32 m = RADIO_SSB_MEMS + i * 5;

        if (RAM(u8, m + 2) > 5)
            RAM(u8, m + 2) = 4;                 /* a largura do VFO no SSB (0x01E3DB62) */
        if (!bfo_vale(RAM(u8, m + 3) | RAM(u8, m + 4) << 8))
            RAM(u8, m + 3) = RAM(u8, m + 4) = 0;
    }
    /* e as copias que o chip vai receber, que a entrada e a troca de modulacao ja encheram */
    if (RADIO_LARGURA > 5)
        RADIO_LARGURA = 4;
    if (RADIO_LNA > 36)
        RADIO_LNA = 0;
    if (!bfo_vale(RADIO_BFO))
        RADIO_BFO = 0;
}
#endif

/* A espera da partida do radio (0x01E4A780) e da troca de modulacao (0x01E3DE52): no lugar de
 * "Radio Initialization / Please Wait...". */
SEPARADA static void radio_inicio_cena(void)
{
    static const char espera[] = "STARTING...";

    pinta(3, 44, 157, 92, COR_VERDE);
    pinta(4, 45, 156, 91, COR_CARTAO);
    texto(80 - largura(radio_nome_radio, 3) / 2, 52, radio_nome_radio, 3, COR_VERDE);   /* v182: o nome da pasta */
    texto(80 - largura(espera, 1) / 2, 78, espera, 1, COR_CINZA);
}

/* ---------- a tela inteira ou faixas dela ---------- */

#define TELA_INICIO_RADIO 0x80              /* nao e modo de fabrica: so a espera da partida */

struct telas {
    u8 modo, variante, item;    /* variante: no scan QT, 1 = rodando; no radio, o que a frequencia mostra */
    struct menu_b m;
    struct estado e;
};

static void le_telas(struct telas *t, unsigned modo, unsigned variante, unsigned item)
{
    t->modo = modo;
    t->variante = variante;
    t->item = item;
    le_estado(&t->e);
    if (modo == 1)
        le_menu(&t->m);
}

/* A cena de um modo: a barra, o resumo (menu e scan QT) e a parte propria, cada uma chamada daqui,
 * lado a lado, para os quadros delas nao se somarem na pilha. */
static void cena_telas(const struct telas *t)
{
    unsigned pasta = t->modo == 1 && t->m.pasta;

    if (t->modo == 1 && CAIXA_APRS) {      /* so a caixa da tela MESSAGES (v112), numa borda ambar de 2 px */
        menu_cena(&t->m);                  /* nos quatro lados, por cima do traco do titulo */
        pinta(0, CAIXA_Y0, 160, CAIXA_Y0 + 2, COR_TEXTO_AMBAR);
        pinta(0, 126, 160, 128, COR_TEXTO_AMBAR);
        pinta(0, CAIXA_Y0, 2, 128, COR_TEXTO_AMBAR);
        pinta(158, CAIXA_Y0, 160, 128, COR_TEXTO_AMBAR);
        return;
    }
    if (NA_JANELA(0, ALTURA_ESTADO))
        barra(&t->e);
    if (((t->modo == 1 && !pasta) || t->modo == 17) && NA_JANELA(ALTURA_ESTADO, TOPO_MENU))
        resumo(&t->e, ALTURA_ESTADO + 2);
    if (pasta)
        pasta_cena(&t->m);
    else if (t->modo == 1)
        menu_cena(&t->m);
    else if (t->modo == 2)
        radio_cena(t->item, t->variante);
    else if (t->modo == 17)
        scanqt_cena(t->variante);
    else if (t->modo == TELA_INICIO_RADIO)
        radio_inicio_cena();
    /* no espectro (20) so a barra: cada pedaco vem depois, pela rotina dele */
}

/* As linhas [y0, y1) da tela, em janelas de ate 32 linhas. */
static void desenha_telas(const struct telas *t, unsigned y0, unsigned y1)
{
    for (; y0 < y1; y0 += 32) {
        janela_b(0, 160, y0, y1 < y0 + 32 ? y1 : y0 + 32, COR_FUNDO);
        cena_telas(t);
        ENVIA();
    }
}

#ifndef PREVIA
/* So o resumo do lado em evidencia (menu e scan QT), sem a estrutura das telas: e o que o gancho do
 * lado desenha, raso, porque o motor de menus o chama no fim de cada redesenho. Fora do .livre desde a v186. */
MORTO39 static void desenha_resumo(void)
{
    struct estado e;
    unsigned y;

    le_estado(&e);
    for (y = ALTURA_ESTADO; y < TOPO_MENU; y += 32) {
        janela_b(0, 160, y, TOPO_MENU < y + 32 ? TOPO_MENU : y + 32, COR_FUNDO);
        resumo(&e, ALTURA_ESTADO + 2);
        ENVIA();
    }
}
#endif

/* ---------- a tensao na partida (v38) e com o 0 segurado (v52) ----------
 * Com a mensagem de partida em tensao (b[0x14B88] & 3, 0x01E55EBC), a partida limpa a tela, le o ADC
 * (0x01E45FB0), faz x 444 / 1000 (decimos de volt) e escreve "   Volta" e a tensao por cima da 8a
 * posicao de "   Voltage" - o "ge" se perdia. Com o 0 segurado (acao 33 das teclas, 0x01E4CE96), a
 * mesma conta numa caixa por cima da tela, 1 s, e depois a tela inteira de novo. A tela B mostra as
 * duas no mesmo cartao. E rasa (sem a estrutura das outras telas) porque roda na partida, que ja e
 * funda. */
#define TENSAO_X0  3                       /* o cartao: [3, 157) x [40, 96) */
#define TENSAO_X1  157
#define TENSAO_Y0  40
#define TENSAO_Y1  96

SEPARADA static void tensao_cena(unsigned decimos)
{
    static const char titulo[] = "VOLTAGE";
    char s[8], *p;

    pinta(TENSAO_X0, TENSAO_Y0, TENSAO_X1, TENSAO_Y1, COR_VERDE);
    pinta(TENSAO_X0 + 1, TENSAO_Y0 + 1, TENSAO_X1 - 1, TENSAO_Y1 - 1, COR_CARTAO);
    texto(80 - largura(titulo, MEDIA) / 2, 50, titulo, MEDIA, COR_CINZA);
    p = numero(s, decimos / 10, 1);
    *p++ = '.';
    p = numero(p, decimos % 10, 1);
    junta(p, "V");
    texto(80 - largura(s, 3) / 2, 66, s, 3, COR_BRANCO);
}

/* O cartao na janela [x0, x1) das linhas [y0, y1), em faixas de ate 32 linhas (o buffer de video): a
 * tela inteira na partida, so a area do cartao por cima da tela no ar com o 0 segurado. */
static void tensao_faixas(unsigned decimos, unsigned x0, unsigned x1, unsigned y0, unsigned y1)
{
    unsigned y;

    for (y = y0; y < y1; y += 32) {
        janela_b(x0, x1, y, y + 32 < y1 ? y + 32 : y1, COR_FUNDO);
        tensao_cena(decimos);
        ENVIA();
    }
}

/* ---------- o espectro (modo 20, v41) ----------
 * O firmware desenha o espectro em pedacos, cada um pela sua rotina e na sua janela (secao 11 de
 * docs/engenharia-reversa.md). A tela B troca cada pedaco pelo seu, na mesma ordem dos de fabrica:
 *   y  16..35   a quantidade de pontos, a frequencia (ou o que se digita) e AM/FM;
 *   y  35..49   o passo, a frequencia do pico da passada e o dBm;
 *   y  49..113  o grafico, 160 x 64, que o laco de fabrica redesenha em 5 fatias de 32 colunas;
 *   y 113..128  as pontas da janela.
 * Cada pedaco so desenha o que e dele, numa janela so dele: o pico e o dBm, por exemplo, mudam em
 * momentos diferentes, e nao ha RAM onde guardar um para redesenhar junto com o outro. */
#define ESP_L1       ALTURA_ESTADO
#define ESP_L2       35
#define ESP_GRAFICO  49
#define ESP_EIXO     113
#define ESP_X_FREQ   34                    /* [0, 34) pontos, [34, 134) frequencia, [134, 160) AM/FM */
#define ESP_X_MODO   134
#define ESP_X_PICO   44                    /* [0, 44) passo, [44, 114) pico, [114, 160) dBm */
#define ESP_X_DBM    114
#define COR_PAINEL   COR_CARTAO

/* A frequencia (em 10 Hz) grande, com os dois ultimos digitos pequenos; digitando, a mascara de
 * fabrica (0x01E4AFC2: "---.-----") com os digitos por cima, na ordem. */
static void esp_freq(u32 f, unsigned digitando)
{
    char s[12], d[8], pequeno[3];
    unsigned i, x;

    if (digitando) {
        for (i = 0; i < DIGITADOS && i < sizeof d - 1; i++)
            d[i] = RAM(u8, DIGITOS + i);
        d[i] = 0;
        digitados(s, "---.-----", d);
    } else {
        frequencia(s, f, 5);
    }
    pequeno[0] = s[7];
    pequeno[1] = s[8];
    pequeno[2] = s[7] = 0;
    x = texto(ESP_X_FREQ + 4, ESP_L1 + 3, s, 2, COR_FREQ) + 1;
    texto(x, ESP_L1 + 10, pequeno, 1, COR_CINZA);
}

/* n e p chegam ja limitados (espectro_rotulos, bancos.c). */
NAS_VOZES static void esp_pontos(unsigned n)
{
    DADO_NAS_VOZES static const char rotulos[6][5] = {"X160", "X80", "X40", "X20", "X640", "X320"};

    etiqueta(3, ESP_L1 + 4, rotulos[n], COR_CHIP_CANAL, COR_TEXTO, 0);
}

/* A modulacao do espectro ([0x6ED4]): a de fabrica (0x01E4B04C) escolhe o texto por m & 1, "FM" ou
 * "AM" (a tabela 0x01E5EBB4 tem so os dois). */
static void esp_modo(unsigned m)
{
    etiqueta(157, ESP_L1 + 4, m & 1 ? "AM" : "FM", COR_CHIP_RX, COR_TEXTO_RX, 1);
}

NAS_VOZES static void esp_passo(unsigned p)
{
    DADO_NAS_VOZES static const char rotulos[6][6] = {"6.25K", "8.33K", "12.5K", "20.0K", "25.0K", "10.0K"};

    etiqueta(3, ESP_L2 + 2, rotulos[p], COR_CHIP_CANAL, COR_TEXTO, 0);
}

static void esp_pico(u32 f)
{
    char s[12];
    unsigned x = texto(ESP_X_PICO + 3, ESP_L2 + 4, ICONE_PICO, 1, COR_VERDE) + 2;

    frequencia(s, f, 5);
    texto(x, ESP_L2 + 4, s, 1, COR_VERDE);
}

/* O dBm do firmware ("%03ddBm"): o numero em branco e a unidade em cinza, encostados a direita. */
static void esp_dbm(int v)
{
    char s[8], *p = s;
    unsigned x = 157 - largura("DBM", 1);

    if (v < 0)
        *p++ = '-';
    numero(p, v < 0 ? -v : v, v < 0 ? 2 : 3);
    texto(x, ESP_L2 + 4, "DBM", 1, COR_CINZA);
    texto(x - 2 - largura(s, 1), ESP_L2 + 4, s, 1, COR_BRANCO);
}

/* As pontas da janela, embaixo do grafico, com a linha de base e as marcas do comeco, do meio e do
 * fim (as tres de fabrica, x 14, 80 e 145, ficavam embaixo das pontas). */
static void esp_eixo(u32 inicio, u32 fim)
{
    char s[12];

    pinta(0, ESP_EIXO, 160, ESP_EIXO + 1, COR_LINHA);
    pinta(0, ESP_EIXO + 1, 1, ESP_EIXO + 4, COR_LINHA);
    pinta(79, ESP_EIXO + 1, 81, ESP_EIXO + 4, COR_LINHA);
    pinta(159, ESP_EIXO + 1, 160, ESP_EIXO + 4, COR_LINHA);
    frequencia(s, inicio, 5);
    texto(2, ESP_EIXO + 6, s, 1, COR_CINZA);
    frequencia(s, fim, 5);
    texto(158 - largura(s, 1), ESP_EIXO + 6, s, 1, COR_CINZA);
}

/* O grafico, em coordenadas da tela, sobre o painel: as linhas de 1/4 em 1/4 de [x0, x1), uma coluna
 * (altura 0..64; a que esta sendo medida em branco, as outras em verde com o topo claro) e a linha
 * do limite em y, tracejada em ambar. */
static void esp_grade(unsigned x0, unsigned x1)
{
    unsigned y;

    for (y = ESP_GRAFICO + 16; y < ESP_GRAFICO + 64; y += 16)
        pinta(x0, y, x1, y + 1, COR_CHIP_CANAL);
}

NAS_VOZES static void esp_coluna(unsigned x, unsigned altura, unsigned atual)
{
    unsigned topo = ESP_GRAFICO + 64 - altura;

    if (!altura)
        return;
    pinta(x, topo, x + 1, ESP_GRAFICO + 64, atual ? COR_BRANCO : COR_ESP_BARRA);
    if (!atual)
        pinta(x, topo, x + 1, topo + 1, COR_TEXTO_RX);
}

static void esp_limite(unsigned x0, unsigned x1, unsigned y)
{
    for (x0 &= ~3u; x0 < x1; x0 += 4)
        pinta(x0, y, x0 + 2, y + 1, COR_TEXTO_AMBAR);
}

/* ---------- APRS RX (v65; v70 com o historico e os contadores; v71 com o MDF; v74 lido da flash) ----------
 * A tela do laco de recepcao do APRS (mensagem.c, aprs_rx_grava), a tela inteira: no alto onde se ouve
 * (como o MDF do lado pede), o FILTER (cinza se a tecla 0 o desligou, v111) e a posicao no historico; dois
 * registros do historico em duas linhas cada, o de cima o mais novo e num fundo proprio; aberto, so o de
 * cima, inteiro (ate 6 linhas); a mensagem para o meu indicativo em ambar; embaixo, num fundo proprio, o P
 * (v112: os syncs nas duas polaridades, o que o modem pegou; ate a v111, S, B e F) e as teclas.
 * num: o FILTER desligado, posicao, quantos, syncs na marca, syncs no espaco, BAD, FIX. Os textos (ate TEXTO_MAX, 120) ficam so na flash, e
 * cada linha e lida dela na hora de desenhar (aprs_linhas): o laco que chama ja tem o quadro e o
 * decodificador na pilha, e esta cadeia tem de caber no resto dos 740 B de fabrica. */

/* O texto do registro de a (0 = nenhum) de y para baixo, em ate n linhas de 24 quebrando num espaco, em
 * ambar se e mensagem para o meu indicativo, e em ciano se fui eu que mandei (v210). Se nao couber, a etiqueta MORE vai
 * embaixo da ultima linha (v111; ate a v110, ao lado, com a linha cortada para ela caber), e o OK abre. */
#ifdef PREVIA
#define NO_CHIP(a)  1                      /* a previa imita o chip em 0x8000 */
#else
#define NO_CHIP(a)  ((a) >> 16 == 0xD)         /* os historicos; ha dados da RAM acima de 0xC0000, em 0x10F000 (v149) */
#endif
SEPARADA static void le_linha(u32 a, char *s, unsigned n)
{
    if (NO_CHIP(a))
        LE_FLASH(a, s, n);
    else                                   /* o Morse chegando, na RAM (v144) */
        while (n--)
            *s++ = *(const char *)(__SIZE_TYPE__)a++;
}

SEPARADA static void aprs_linhas(u32 a, unsigned y, unsigned n)
{
    char s[26];
    unsigned k, j, cor;

    if (!a)
        return;
    le_linha(a, s, 2);
    if ((u8)s[0] != 0x5A)                  /* sem o "usado": gravado pela metade (v75), fica em branco */
        return;
    cor = s[1] == 2 ? COR_TEXTO_BANCO : s[1] ? COR_TEXTO_AMBAR : COR_TEXTO;   /* 2 e a ENVIADA (v210, mensagem.c) */
    for (a += 2; n--; y += 12) {
        le_linha(a, s, 25);
        for (k = 0; k < 25 && s[k]; k++)
            ;
        if (!k)
            return;
        if (k == 25) {                     /* passa da linha: quebra no ultimo espaco depois do 12o */
            for (k = 24; k > 12 && s[k] != ' '; k--)
                ;
            if (s[k] != ' ')
                k = 24;
        }
        j = k + (s[k] == ' ');             /* onde a linha seguinte comeca */
        if (!n && s[k])                    /* a ultima, e o texto continua: a etiqueta MORE (v103); o j */
            j = 0;                         /* ja nao serve (o laco acaba), e marca sem variavel a mais */
        s[k] = 0;
        if (NA_JANELA(y, y + 12))
            texto(4, y, s, 1, cor);
        if (!j && NA_JANELA(y + 9, y + 20))   /* embaixo da linha, no vao antes do traco (v111) */
            etiqueta(3, y + 9, "MORE", COR_CHIP_VERMELHO, COR_SEG_VERMELHO, 0);
        a += j;
    }
}

SEPARADA static void aprs_cena(u32 a0, unsigned aberto, const u16 *num)
{
    /* as teclas do rodape e o que cada uma faz, em pares, uma cadeia so (v114: sem os dois vetores) */
    static const char RODAPE[] = "#\0MSG\0HOLD #\0TO\0" "0\0FLT\0OK\0OPEN\0*\0OFF\0HOLD EXIT\0CLR";
    char s[14];                            /* o nome do canal (12) ou "65535/65535", e o 0 */
    const char *r = RODAPE;
    unsigned i = LADO_B != 0, x, morse = aberto & 64;   /* v144: a tela lendo Morse, sem o FILTER, o P, o TO e o 0 */

    if (aberto & 32) {                     /* v149: enviando, so a palavra; v152: com o bit 7, a lanterna, so o branco */
        if (aberto & 128)
            pinta(0, 0, 160, 128, 0xFFFF);
        else
            texto(80 - largura("SENDING", 2) / 2, 54, "SENDING", 2, COR_SEG_VERMELHO);
        return;
    }
    aberto &= 1;

    if (NA_JANELA(0, 18)) {
        pinta(0, 0, 160, 17, COR_ESTADO);
        /* onde se ouve (v71): o lado em evidencia (a entrada do menu desarma a dupla escuta), como o MDF
         * dele pede - no VFO, a frequencia -, no lugar do "APRS RX" */
        if ((MODO_TRABALHO >> (i * 4) & 15) != 1 || EXIBICAO(i) == 1)
            frequencia(s, le32(VFO(i)), 5);
        else if (EXIBICAO(i) == 0)
            nome_ou_sem(s, i);
        else
            texto_canal(s, CANAL(i) + 1);
        i = etiqueta(4, 3, s, COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 0);
        if (num[0] && !morse)              /* a tecla 0 desligou o FILTER (v111): o canal e os menus */
            etiqueta(i, 3, "FILTER", COR_ESTADO, COR_CINZA, 0);   /* apagado: sem o fundo do selo */
        else                               /* ligado (v103, filtro_rx) */
            etiqueta(i, 3, morse ? "MORSE" : "FILTER", COR_CHIP_RX, COR_TEXTO_RX, 0);
        if (num[2]) {
            numero(junta(numero(s, num[1], 1), "/"), num[2], 1);
            texto(156 - largura(s, 1), 5, s, 1, COR_CINZA);
        }
        pinta(0, 17, 160, 18, COR_LINHA);
    }
    if (a0)                                /* o de cima e o da posicao no alto: num fundo verde, que se ve
                                            * bem no LCD (v74); aberto, a area toda */
        pinta(3, 20, 157, aberto ? 102 : 56, COR_CHIP_RX);
    if (NA_JANELA(102, 128)) {
        /* o rodape num fundo proprio (v75; o da barra de cima, na v74, saiu quase preto): em cima o P e as
         * teclas da caixa e do FILTER (v112), embaixo as outras, em etiquetas, com o que cada uma faz */
        pinta(0, 102, 160, 103, COR_LINHA);
        pinta(0, 103, 160, 128, COR_SEG_FUNDO);
        pinta(0, 115, 160, 116, COR_LINHA);
        numero(s, num[3] + num[4], 1);
        x = texto(texto(4, 106, morse ? "WPM" : "P", 1, COR_CINZA) + 4, 106, s, 1, COR_TEXTO) + 3;
        pinta(x, 103, x + 1, 115, COR_LINHA);
        for (i = 0, x += 4; i < 6; i++) {
            unsigned y = i < 3 ? 104 : 117, c;

            if (i == 3)
                x = 3;
            if (morse && i == 1) {         /* o HOLD # e o 0 ficam de fora */
                r += 16;
                i++;
                continue;
            }
            c = etiqueta(x, y, r, COR_ESTADO, COR_TEXTO, 0);
            if (*r == 'H')                 /* segurada: o HOLD apagado no mesmo quadrado (a fonte nao tem
                                            * minusculas) */
                texto(x + 3, y + 2, "HOLD", 1, COR_CINZA);
            while (*r++)
                ;
            x = texto(c, y + 2, i == 3 && aberto ? "BACK" : r, 1, COR_CINZA) + 3;   /* v207: era 4, e o CLR ia a borda */
            while (*r++)
                ;
        }
    }
}

/* As faixas de 32 linhas pedidas (bit 0 a de cima): o laco do RX pede uma por vez entre as leituras do
 * modem (v74). */
void tela_aprs(u32 a0, u32 a1, unsigned aberto, const u16 *num, unsigned faixas)
{
    unsigned y;

    for (y = 0; y < 128; y += 32)
        if (faixas >> (y >> 5) & 1) {
            janela_b(0, 160, y, y + 32, COR_FUNDO);
            aprs_cena(a0, aberto, num);
            if (aberto & 1) {              /* o texto daqui, nao do aprs_cena: um quadro a menos na pilha (v144) */
                aprs_linhas(a0, 22, 6);    /* 2 px acima: o MORE da 6a linha cabe antes do rodape (v111) */
            } else {
                aprs_linhas(a0, 24, 2);
                pinta(4, 59, 156, 60, COR_LINHA);
                aprs_linhas(a1, 68, 2);
            }
            ENVIA();
        }
}

/* ---------- SSTV (v188) ----------
 * A espera da tela do SSTV (sstv.c, sstv_grava), enquanto nenhuma imagem chega, e a ajuda (a tecla #). A imagem, quando
 * vem, ocupa a tela inteira e e desenhada pelo sstv.c, linha a linha. As duas telas tem a barra do SSTV em cima e, embaixo,
 * o rodape da tela MESSAGES: as teclas em etiquetas, com o que cada uma faz em cinza. */
static void sstv_barra(const char *estado, unsigned cor)
{
    pinta(0, 0, 160, 17, COR_ESTADO);
    etiqueta(4, 3, "SSTV", COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 0);
    texto(156 - largura(estado, 1), 5, estado, 1, cor);
    pinta(0, 17, 160, 18, COR_LINHA);
}

/* Uma tecla do rodape; devolve onde a seguinte comeca. */
static unsigned sstv_tecla(unsigned x, unsigned y, const char *tecla, const char *faz)
{
    return texto(etiqueta(x, y, tecla, COR_ESTADO, COR_TEXTO, 0), y + 2, faz, 1, COR_CINZA) + 4;
}

/* A espera: o estado (ou o aviso, em ambar), o ultimo modo recebido, a frequencia media que o microfone ouve, grande, e,
 * no rodape, o nivel dele, que diz se ele ouve o som, e as teclas. Sem frequencia do canal: o SSTV nao vem dele. */
void tela_sstv(const char *estado, const char *modo, unsigned tom, unsigned nivel)
{
    char s[24];
    unsigned y, ouve = nivel >= 300, barra = 26 + (nivel > 32767 ? 32767 : nivel) * 48 / 32768;

    if (ouve)
        junta(numero(s, tom, 1), " HZ");
    else
        junta(s, "- HZ");
    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        sstv_barra(estado, *estado == 'W' ? COR_CINZA : COR_TEXTO_AMBAR);
        texto(4, 24, *modo ? "LAST MODE" : "MODE", 1, COR_CINZA);
        texto(156 - largura(*modo ? modo : "AUTO BY VIS", 1), 24, *modo ? modo : "AUTO BY VIS", 1, COR_TEXTO);
        texto(80 - largura(s, 2) / 2, 44, s, 2, ouve ? COR_TEXTO : COR_CINZA);
        texto(80 - largura("PLAY SSTV NEAR THE MIC", 1) / 2, 76, "PLAY SSTV NEAR THE MIC", 1, COR_CINZA);
        /* o rodape: em cima o nivel do microfone e o OK, embaixo o # e o EXIT */
        pinta(0, 102, 160, 103, COR_LINHA);
        pinta(0, 103, 160, 128, COR_SEG_FUNDO);
        pinta(0, 115, 160, 116, COR_LINHA);
        texto(4, 106, "MIC", 1, COR_CINZA);
        pinta(26, 106, 74, 113, COR_FUNDO);
        pinta(26, 106, barra, 113, nivel >= 32000 ? COR_TEXTO_AMBAR : COR_VERDE);
        pinta(78, 103, 79, 115, COR_LINHA);
        sstv_tecla(82, 104, "OK", "CLEAR");
        sstv_tecla(sstv_tecla(3, 117, "#", "HELP"), 117, "EXIT", "BACK");
        ENVIA();
    }
}

/* A ajuda: por que o SSTV so vem do microfone. As linhas, uma cadeia so, separadas por 0 (a vazia separa os dois
 * paragrafos). */
void tela_sstv_ajuda(void)
{
    static const char AJUDA[] = "SSTV IS DECODED ONLY FROM\0THE MICROPHONE: PLAY THE\0SSTV AUDIO NEAR THE MIC.\0\0"
                                "THE RADIO CANNOT DECODE\0WHAT IT RECEIVES: THE RX\0AUDIO DOES NOT REACH THE\0"
                                "CPU (HARDWARE LIMIT).";
    const char *a;
    unsigned y, l;

    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        sstv_barra("HELP", COR_TEXTO_AMBAR);
        for (a = AJUDA, l = 22; l < 110; l += 11) {
            texto(4, l, a, 1, COR_TEXTO);
            while (*a++)
                ;
        }
        pinta(0, 114, 160, 115, COR_LINHA);
        pinta(0, 115, 160, 128, COR_SEG_FUNDO);
        sstv_tecla(3, 116, "EXIT", "BACK");
        ENVIA();
    }
}

/* ---------- SIGNAL (v190) ----------
 * A tela da pasta TOOLS (medidores.c, sinal_grava): uma linha por medida, o rotulo em cinza e o valor em branco, e o
 * rodape da tela MESSAGES. Os textos numa cadeia so, no TEMPRA (DADO_NO_TEMPRA), pedidos pelo numero. */
#include "medidores.h"

enum { T_SIGNAL, T_HOLD, T_OPEN, T_CLOSED, T_RSSI, T_SNR, T_OFFSET, T_TONE, T_AUDIO, T_NEAR, T_NOISE, T_GLITCH, T_DBM,
       T_HZ, T_AFC_OFF, T_TRACO, T_DN, T_UP, T_OK, T_S9, T_S, T_POR_CENTO, T_TRACK, T_ESTRELA, T_DB, T_CERQUILHA,
       T_SET_SQL, T_SQL_S, T_ESPACO };
DADO_NO_TEMPRA static const char SINAL_TXT[] = "SIGNAL\0HOLD\0OPEN\0CLOSED\0RSSI\0SNR\0OFFSET\0TONE\0AUDIO\0NEAR\0NOISE\0"
                                               "GLITCH\0 DBM\0 HZ\0AFC OFF\0-\0DN\0UP\0OK\0S9+\0S\0%\0TRACK\0*\0 DB\0#\0"
                                               "SET SQL\0SQL S\0 ";

NO_TEMPRA static const char *sinal_txt(unsigned k)
{
    const char *a = SINAL_TXT;

    while (k--)
        while (*a++)
            ;
    return a;
}

/* Numero com sinal; devolve o fim. */
NO_TEMPRA static char *sinal_numero(char *s, int v)
{
    if (v < 0) {
        *s++ = '-';
        v = -v;
    } else if (v > 0) {
        *s++ = '+';
    }
    return numero(s, (unsigned)v, 1);
}

/* Uma barra de x0 a x1 em y (7 de altura), cheia em p de 100. */
NO_TEMPRA static void sinal_barra(unsigned x0, unsigned x1, unsigned y, int p, unsigned cor)
{
    pinta(x0, y, x1, y + 7, COR_SEG_FUNDO);
    if (p > 0)
        pinta(x0, y, x0 + (x1 - x0) * (unsigned)(p > 100 ? 100 : p) / 100, y + 7, cor);
}

NO_TEMPRA void tela_sinal(const struct medidas *m, unsigned congelado)
{
    char s[24], *p;                        /* o mais longo: "SQL S9 70% 70 DB" */
    const char *a;
    unsigned y, r, c;
    int v;

    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        /* a barra: o SIGNAL e o squelch (ou o HOLD, ou o TRACK ligado); por 2 s depois do #, o que o SET SQL gravou */
        pinta(0, 0, 160, 17, COR_ESTADO);
        etiqueta(4, 3, sinal_txt(T_SIGNAL), COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 0);
        if (m->sql_s) {
            p = numero(junta(s, sinal_txt(T_SQL_S)), m->sql_s, 1);
            p = junta(numero(junta(p, sinal_txt(T_ESPACO)), 20u + 5u * m->sql_snr, 1), sinal_txt(T_POR_CENTO));
            junta(numero(junta(p, sinal_txt(T_ESPACO)), 20u + 5u * m->sql_voz, 1), sinal_txt(T_DB));
            texto(156 - largura(s, 1), 5, s, 1, COR_VERDE);
        } else {
            a = sinal_txt(congelado ? T_HOLD : m->rastreio ? T_TRACK : m->aberto ? T_OPEN : T_CLOSED);
            texto(156 - largura(a, 1), 5, a, 1,
                  congelado || m->rastreio ? COR_TEXTO_AMBAR : m->aberto ? COR_VERDE : COR_CINZA);
        }
        pinta(0, 17, 160, 18, COR_LINHA);
        for (r = 0; r < 8; r++)                 /* os rotulos: RSSI, SNR, OFFSET, TONE, AUDIO, NEAR, NOISE e GLITCH */
            texto(4, 22 + r * 12, sinal_txt(T_RSSI + r), 1, COR_CINZA);
        /* a forca: dBm e S, o da tela principal (v197: S1 no chiado, 6 dB por S; acima do S9, S9+dB) */
        if (m->dbm == MEDIDA_NADA) {
            texto(52, 22, sinal_txt(T_TRACO), 1, COR_CINZA);
        } else {
            junta(sinal_numero(s, m->dbm), sinal_txt(T_DBM));
            texto(52, 22, s, 1, COR_TEXTO);
            if (m->sobre_s1 >= 96)
                numero(junta(s, sinal_txt(T_S9)), (unsigned)(m->sobre_s1 - 96) / 2, 1);
            else
                numero(junta(s, sinal_txt(T_S)), (unsigned)S_DE(m->sobre_s1), 1);
            texto(156 - largura(s, 1), 22, s, 1, COR_TEXTO_AMBAR);
        }
        /* a relacao sinal/ruido, em barra e % */
        sinal_barra(52, 124, 35, m->snr, COR_VERDE);
        junta(numero(s, (unsigned)m->snr, 1), sinal_txt(T_POR_CENTO));
        texto(156 - largura(s, 1), 34, s, 1, COR_TEXTO);
        /* o desvio do transmissor: verde ate 500 Hz, ambar ate 2 kHz, vermelho depois */
        v = m->desvio;
        if (!m->afc_ligado) {
            texto(52, 46, sinal_txt(T_AFC_OFF), 1, COR_CINZA);
        } else if (v == MEDIDA_NADA) {
            texto(52, 46, sinal_txt(T_TRACO), 1, COR_CINZA);
        } else {
            junta(sinal_numero(s, v), sinal_txt(T_HZ));
            if (v < 0)
                v = -v;
            texto(52, 46, s, 1, v < 500 ? COR_VERDE : v < 2000 ? COR_TEXTO_AMBAR : COR_SEG_VERMELHO);
        }
        /* o tom do audio */
        if (m->tom == MEDIDA_NADA) {
            texto(52, 58, sinal_txt(T_TRACO), 1, COR_CINZA);
        } else {
            junta(numero(s, (unsigned)m->tom, 1), sinal_txt(T_HZ));
            texto(52, 58, s, 1, COR_TEXTO);
        }
        /* o nivel do audio (o 0x6F, em dB pela Beken; no radio do dono a voz deu 64, o chiado 73 e a portadora muda 24) */
        sinal_barra(52, 112, 71, m->audio * 100 / 110, COR_TEXTO_RX);
        junta(numero(s, (unsigned)m->audio, 1), sinal_txt(T_DB));
        texto(156 - largura(s, 1), 70, s, 1, COR_CINZA);
        /* os canais ao lado: ambar a partir de 55 (o vizinho transmitindo deu 65 a 75, o vazio 6 a 44) */
        for (r = 0; r < 2; r++) {
            v = r ? m->acima : m->abaixo;
            c = 52 + r * 54;
            texto(c, 82, sinal_txt(r ? T_UP : T_DN), 1, COR_CINZA);
            sinal_barra(c + 14, c + 50, 83, v * 100 / 90, v >= 55 ? COR_TEXTO_AMBAR : COR_CINZA);
        }
        /* o ruido e o glitch, cada um na sua linha */
        numero(s, (unsigned)m->ruido, 1);
        texto(52, 94, s, 1, COR_TEXTO);
        numero(s, (unsigned)m->glitch, 1);
        texto(52, 106, s, 1, COR_TEXTO);
        /* o rodape numa linha so: sao tres teclas */
        pinta(0, 115, 160, 116, COR_LINHA);
        pinta(0, 116, 160, 128, COR_SEG_FUNDO);
        c = sstv_tecla(3, 117, sinal_txt(T_OK), sinal_txt(T_HOLD));
        if (m->afc_ligado)                 /* o TRACK so com o AFC interno ligado */
            c = sstv_tecla(c, 117, sinal_txt(T_ESTRELA), sinal_txt(T_TRACK));
        sstv_tecla(c, 117, sinal_txt(T_CERQUILHA), sinal_txt(T_SET_SQL));
        ENVIA();
    }
}

/* ---------- WATERFALL (v190; a tela da v195) ----------
 * A cascata (medidores.c, cascata_grava): no titulo o passo, o FM ou AM e, com a tela congelada, o HOLD em ambar; embaixo
 * dele o centro grande, com o comeco e o fim da janela pequenos dos lados (ou o centro sendo digitado, sobre a mascara);
 * depois o espectro da passada atual e as ultimas passadas, a mais nova em cima, cada ponto com 2 px de largura e a cor
 * pela forca: o valor e o dBm + 160. O rodape so tem as teclas que nao se adivinham (o EXIT todos sabem). */
#define CASC_FREQ    18                    /* o centro grande (14 px); o comeco e o fim pequenos, na linha de baixo dele */
#define CASC_EIXO    35                    /* a linha com as marcas do comeco, do centro e do fim */
#define CASC_PAINEL  56                    /* o espectro de CASC_EIXO + 1 ate aqui */
#define CASC_FIM     (CASC_PAINEL + 2 * CASCATA_LINHAS)   /* o rodape (114): cada passada tem 2 px de altura (v208) */
DADO_NO_TEMPRA static const char CASCATA_TXT[] = "WATERFALL\0HOLD\0OK\0STEP\0*\0AM/FM\0#\0K\0FM\0AM";
DADO_NO_TEMPRA static const u16 CASCATA_CORES[8] = {
    0x0008, 0x0012, 0x001F, 0x041F, 0x2E8A, 0xFFE0, 0xFC00, 0xF800   /* -120 dBm para baixo ... -60 para cima */
};

NO_TEMPRA static const char *cascata_txt(unsigned k)
{
    const char *a = CASCATA_TXT;

    while (k--)
        while (*a++)
            ;
    return a;
}

/* A cor de um ponto: abaixo de -120 dBm (40) o azul escuro, um degrau a cada 10 dB, e de -60 (100) para cima o vermelho. */
NO_TEMPRA static unsigned cascata_cor(unsigned v)
{
    return CASCATA_CORES[v < 40 ? 0 : v >= 100 ? 7 : (v - 40) / 10 + 1];
}

/* O espectro da passada, os pontos i0 a i1 - 1, de -120 dBm (40) a -20 (140), no painel com a linha do meio e a do
 * centro. */
NO_TEMPRA static void casc_espectro(const u8 *atual, unsigned i, unsigned i1)
{
    unsigned h = CASC_PAINEL - CASC_EIXO - 1, r;

    pinta(0, CASC_EIXO + 1, 160, CASC_PAINEL, COR_PAINEL);
    pinta(0, CASC_EIXO + 1 + h / 2, 160, CASC_EIXO + 2 + h / 2, COR_CHIP_CANAL);
    pinta(79, CASC_EIXO + 1, 81, CASC_PAINEL, COR_CHIP_CANAL);
    for (; i < i1; i++) {
        r = atual[i] <= 40 ? 0 : atual[i] >= 140 ? h : (atual[i] - 40u) * h / 100u;
        if (r)
            pinta(i * 2, CASC_PAINEL - r, i * 2 + 2, CASC_PAINEL, cascata_cor(atual[i]));
    }
}

/* As passadas que caem na janela aberta; os vizinhos da mesma cor vao num retangulo so. */
NO_TEMPRA static void casc_linhas(const u8 *linhas)
{
    unsigned y, i, j, cor;

    for (y = CASC_PAINEL; y < CASC_FIM; y += 2, linhas += CASCATA_PONTOS)
        if (y + 2 > JAN_Y0 && y < JAN_Y1)
            for (i = 0; i < CASCATA_PONTOS; i = j) {
                cor = cascata_cor(linhas[i]);
                for (j = i + 1; j < CASCATA_PONTOS && cascata_cor(linhas[j]) == cor; j++)
                    ;
                pinta(i * 2, y, j * 2, y + 2, cor);
            }
}

NO_TEMPRA void tela_cascata_pontos(const u8 *atual, unsigned i0, unsigned i1)
{
    janela_b(i0 * 2, i1 * 2, CASC_EIXO + 1, CASC_PAINEL, COR_FUNDO);   /* sempre a mesma cor: com outra, a pilha cresce */
    casc_espectro(atual, i0, i1);
    ENVIA();
}

NO_TEMPRA void tela_cascata_linhas(const u8 *linhas)
{
    unsigned y;

    for (y = CASC_PAINEL; y < CASC_FIM; y += CASCATA_LINHAS) {   /* em duas janelas: a metade da altura em cada uma */
        janela_b(0, 160, y, y + CASCATA_LINHAS, COR_FUNDO);
        casc_linhas(linhas);
        ENVIA();
    }
}

NO_TEMPRA void tela_cascata(const u8 *atual, const u8 *linhas, u32 centro, unsigned passo, unsigned congelado,
                            unsigned am, const char *digitos)
{
    char s[8], ini[12], meio[12], fim[12], *p;
    unsigned y, x;

    /* o passo em kHz, como no espectro ("6.25K", "8.33K", "10.0K", "12.5K", "20.0K", "25.0K"), e as pontas da janela
     * de 80 pontos em MHz com 3 casas, arredondadas (as do passo de 8,33 kHz nao caem em kHz redondo); no centro, o
     * que se esta digitando (6 digitos em kHz, como no espectro) sobre a mascara */
    p = numero(s, passo / 100, 1);
    *p++ = '.';
    p = passo < 1000 ? numero(p, passo % 100, 2) : numero(p, passo % 100 / 10, 1);
    junta(p, cascata_txt(7));
    frequencia(ini, centro - 40 * passo + 50, 3);
    if (*digitos)
        digitados(meio, "---.---", digitos);
    else
        frequencia(meio, centro + 50, 3);
    frequencia(fim, centro + 40 * passo + 50, 3);
    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        pinta(0, 0, 160, 15, COR_ESTADO);
        pinta(0, 15, 160, 16, COR_LINHA);
        etiqueta(3, 2, cascata_txt(0), COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 0);
        x = etiqueta(157, 2, s, COR_CHIP_CANAL, COR_TEXTO, 1);
        x = etiqueta(x - 2, 2, cascata_txt(am ? 9 : 8), COR_CHIP_RX, COR_TEXTO_RX, 1);
        if (congelado)
            etiqueta(x - 2, 2, cascata_txt(1), COR_CHIP_AMBAR, COR_TEXTO_AMBAR, 1);
        texto(2, CASC_FREQ + 7, ini, 1, COR_CINZA);
        texto(80 - largura(meio, 2) / 2, CASC_FREQ, meio, 2, COR_FREQ);
        texto(158 - largura(fim, 1), CASC_FREQ + 7, fim, 1, COR_CINZA);
        /* as marcas do comeco, do centro e do fim, sobre o espectro */
        pinta(0, CASC_EIXO, 160, CASC_EIXO + 1, COR_LINHA);
        pinta(0, CASC_EIXO - 3, 1, CASC_EIXO, COR_CINZA);
        pinta(79, CASC_EIXO - 3, 81, CASC_EIXO, COR_CINZA);
        pinta(159, CASC_EIXO - 3, 160, CASC_EIXO, COR_CINZA);
        casc_espectro(atual, 0, CASCATA_PONTOS);
        casc_linhas(linhas);
        /* o rodape */
        pinta(0, 114, 160, 115, COR_LINHA);
        pinta(0, 115, 160, 128, COR_SEG_FUNDO);
        x = sstv_tecla(3, 116, cascata_txt(2), cascata_txt(3));      /* OK STEP, * AM/FM e # HOLD */
        x = sstv_tecla(x, 116, cascata_txt(4), cascata_txt(5));
        sstv_tecla(x, 116, cascata_txt(6), cascata_txt(1));
        ENVIA();
    }
}

/* ---------- QUICK ACCESS (v198) ----------
 * A tela do rapido.c, como a do UV-17L: a janela de pasta (pasta_cena) embaixo da barra de estado, com o raio no titulo,
 * o numero e o icone de cada pasta nas linhas e, embaixo, o OK e o EXIT. Na escolha, a vaga no titulo, a rolagem e o
 * numero da vaga em que o destino ja esta. E, na mesma janela, o aviso do SYSTEM > KEYPAD (v207). */
#include "rapido.h"

DADO_NO_TEMPRA static const char RAPIDO_TXT[] = "QUICK ACCESS\0NONE\0-\0OK\0EXIT\0OPEN\0BACK\0CHANGE\0DONE\0CHOOSE\0"
                                                "NOTHING CHOSEN YET.\0PICK UP TO 5 MENUS IN\0KEYS > QUICK ACCESS.\0"
                                                "PF2 OR PF3 CAN ALSO\0OPEN THIS SCREEN.\0"
                                                "FLASHLIGHT\0NOAA\0RADIO\0SIGNAL INFO\0SPECTRUM\0SSTV\0WATERFALL\0"
                                                "KEYPAD\0ONLY FOR THE BJ-8300\0ONLY FOR THE HF123D\0ONLY FOR THE BJ-7800\0"
                                                "THIS CHANGES WHAT THE\0FRONT KEYS DO. IF YOUR\0"
                                                "RADIO IS ANOTHER ONE,\0PRESS EXIT.\0CANCEL";
enum { R_TITULO, R_NONE, R_TRACO, R_OK, R_EXIT, R_OPEN, R_BACK, R_CHANGE, R_DONE, R_CHOOSE, R_VAZIA, R_AJUDA,
       R_TELAS = R_AJUDA + 4, R_KEYPAD = R_TELAS + RAPIDO_TELAS, R_SO_PARA, R_PORQUE = R_SO_PARA + 3,
       R_CANCEL = R_PORQUE + 4 };

NO_TEMPRA static const char *rapido_txt(unsigned k)
{
    const char *a = RAPIDO_TXT;

    while (k--)
        while (*a++)
            ;
    return a;
}

/* O nome do destino v: NONE, o da pasta (o do menu) ou o da tela da TOOLS. */
NO_TEMPRA const char *rapido_nome(unsigned v, char *s)
{
    if (!v)
        return rapido_txt(R_NONE);
    if (v <= RAPIDO_PASTAS)
        return item_nome(MENU_BASE, v - 1, s);
    return rapido_txt(R_TELAS + v - 1 - RAPIDO_PASTAS);
}

/* uma letra (um icone ou um algarismo) em ambar */
NO_TEMPRA static unsigned rapido_letra(unsigned x, unsigned y, unsigned c, unsigned e)
{
    char s[2];

    s[0] = (char)c;
    s[1] = 0;
    return texto(x, y, s, e, COR_TEXTO_AMBAR);
}

/* a janela, com o numero da vaga (1 a 5) no titulo na escolha; ou a do aviso, com o ! no lugar do raio */
NO_TEMPRA static void rapido_janela(unsigned vaga, unsigned aviso)
{
    unsigned x = 27;

    pinta(3, JANELA_Y, 157, JANELA_FIM, COR_TEXTO_AMBAR);
    pinta(4, JANELA_Y + 1, 156, JANELA_CORPO - 1, COR_ESTADO);
    pinta(4, JANELA_CORPO, 156, JANELA_FIM - 1, COR_ESTADO);
    rapido_letra(10, JANELA_Y + 3, aviso ? '!' : (u8)ICONE_RAIO[0], 2);
    if (vaga)
        x = rapido_letra(27, JANELA_Y + 5, '0' + vaga, MEDIA) + 5;
    texto_menu(x, JANELA_Y + 4, rapido_txt(aviso ? R_KEYPAD : R_TITULO), 130 - x, COR_CINZA);
}

/* A linha k com o destino v: o numero num (0 nenhum) e o icone da pasta depois dele (o da TOOLS nas telas dela, v207),
 * ou so o icone; o nome, ou "-" na
 * vaga vazia; e, na escolha, o numero da vaga em que ele ja esta (direita, 0 nenhuma). */
NO_TEMPRA static void rapido_linha(unsigned k, unsigned num, unsigned v, unsigned cursor, unsigned direita)
{
    unsigned y = JANELA_CORPO + 3 + k * JANELA_PASSO, x = num ? 28 : 20, fim = 138, vazia = num && !v;
    char s[12];

    if (cursor) {
        pinta(5, y - 1, 148, y + ALTURA_MENU + 1, COR_CHIP_AMBAR);
        rapido_letra(141, y + 2, (u8)ICONE_SETA[0], 1);
    }
    if (num)
        rapido_letra(9, y + 2, '0' + num, 1);
    if (v)
        rapido_letra(num ? 18 : 8, y + 2, v <= RAPIDO_PASTAS ? (u8)ICONE_PASTA_APRS[0] + v - 1 : (u8)ICONE_PASTA_TOOLS[0], 1);
    if (direita) {
        fim = (cursor ? 130 : 138) - 6;
        rapido_letra(fim, y + 2, '0' + direita, 1);
        fim -= 4;
    }
    texto_menu(x, y, vazia ? rapido_txt(R_TRACO) : rapido_nome(v, s), fim - x,
               cursor ? COR_BRANCO : vazia ? COR_CINZA : COR_TEXTO);
}

/* embaixo: o OK e o EXIT em branco, e o que fazem em cinza */
NO_TEMPRA static void rapido_rodape(unsigned ok, unsigned sai)
{
    unsigned y = JANELA_FIM - 13, x;

    pinta(4, y - 3, 156, y - 2, COR_LINHA);
    x = texto(texto(9, y, rapido_txt(R_OK), 1, COR_BRANCO) + 4, y, rapido_txt(ok), 1, COR_CINZA) + 10;
    texto(texto(x, y, rapido_txt(R_EXIT), 1, COR_BRANCO) + 4, y, rapido_txt(sai), 1, COR_CINZA);
}

NO_TEMPRA static void rapido_escolha(const struct rapido_vista *v)
{
    unsigned topo = JANELA_CORPO + 7, altura = JANELA_LINHAS * JANELA_PASSO - 13, k, j, o, d, y;

    rapido_janela(v->vaga + 1u, 0);
    for (k = 0; k < JANELA_LINHAS; k++) {
        o = v->inicio + k;
        for (j = d = 0; o && j < RAPIDAS; j++)
            if (j != v->vaga && v->vagas[j] == o)
                d = j + 1;
        rapido_linha(k, 0, o, o == v->cursor, d);
    }
    if (v->inicio > 0)
        triangulo(ROLA_X - 1, JANELA_CORPO + 2, 0, COR_TEXTO_AMBAR);
    if (v->inicio + JANELA_LINHAS < RAPIDO_OPCOES)
        triangulo(ROLA_X - 1, topo + altura + 2, 1, COR_TEXTO_AMBAR);
    pinta(ROLA_X + 1, topo, ROLA_X + 2, topo + altura, COR_SEG_FUNDO);
    k = altura * JANELA_LINHAS / RAPIDO_OPCOES;
    y = topo + (altura - k) * v->inicio / (RAPIDO_OPCOES - JANELA_LINHAS);
    pinta(ROLA_X, y, ROLA_X + 3, y + k, COR_TEXTO_AMBAR);
}

/* uma linha em ambar e quatro de texto: a ajuda da lista vazia e o aviso do KEYPAD */
NO_TEMPRA static void rapido_ajuda(unsigned titulo, unsigned linhas)
{
    unsigned k;

    texto(9, JANELA_CORPO + 4, rapido_txt(titulo), 1, COR_TEXTO_AMBAR);
    for (k = 0; k < 4; k++)
        texto(9, JANELA_CORPO + 19 + k * 11, rapido_txt(linhas + k), 1, COR_TEXTO);
}

NO_TEMPRA void tela_rapido(const struct rapido_vista *v)
{
    struct estado e;
    unsigned y, k;

    le_estado(&e);
    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        barra(&e);
        if (v->modo == RAPIDO_ESCOLHE)
            rapido_escolha(v);
        else {
            rapido_janela(0, v->modo == RAPIDO_AVISO);
            if (v->modo == RAPIDO_AVISO) {
                rapido_ajuda(R_SO_PARA + v->cursor, R_PORQUE);
                rapido_rodape(R_CHANGE, R_CANCEL);
            } else if (v->modo == RAPIDO_VAGAS) {
                for (k = 0; k < RAPIDAS; k++)
                    rapido_linha(k, k + 1, v->vagas[k], k == v->cursor, 0);
                rapido_rodape(R_CHANGE, R_DONE);
            } else if (v->n) {
                for (k = 0; k < v->n; k++)
                    rapido_linha(k, k + 1, v->itens[k], k == v->cursor, 0);
                rapido_rodape(R_OPEN, R_BACK);
            } else {
                rapido_ajuda(R_VAZIA, R_AJUDA);
                rapido_rodape(R_CHOOSE, R_BACK);
            }
        }
        ENVIA();
    }
}

#ifdef PREVIA
/* O espectro inteiro, so na previa: no radio cada pedaco vem pela sua rotina. */
struct espectro_previa {
    u32 freq, pico, inicio, fim;
    int dbm;
    u8 pontos, passo, modo, digitando, atual, limite;
    u8 alturas[160];
};

void espectro_b(const struct espectro_previa *p)
{
    struct estado e;
    unsigned y, x;

    le_estado(&e);
    for (y = 0; y < 128; y += 32) {
        janela_b(0, 160, y, y + 32, COR_FUNDO);
        barra(&e);
        esp_pontos(p->pontos);
        esp_freq(p->freq, p->digitando);
        esp_modo(p->modo);
        esp_passo(p->passo);
        esp_pico(p->pico);
        esp_dbm(p->dbm);
        pinta(0, ESP_GRAFICO, 160, ESP_GRAFICO + 64, COR_PAINEL);
        esp_grade(0, 160);
        for (x = 0; x < 160; x++)
            esp_coluna(x, p->alturas[x], x == p->atual);
        esp_limite(0, 160, ESP_GRAFICO + 64 - p->limite);
        esp_eixo(p->inicio, p->fim);
        ENVIA();
    }
}

/* A previa desenha a tela inteira de cada modo, lendo a RAM imitada. O menu sai nas mesmas faixas de
 * 32 linhas do firmware, que comecam onde o gancho comeca (tela.c): a janela de pasta de baixo da barra
 * ao fim (16, 48, 80, 112), e fora dela o resumo, o titulo e cada linha a parte. Com as faixas a partir
 * de 0, a previa cortava o cartao do cursor num lugar em que o radio nao corta e nao cortava onde ele
 * corta (v58). */
void telas_b(unsigned modo, unsigned variante)
{
    struct telas t;
    unsigned y;

    le_telas(&t, modo, variante, modo == 2 ? RADIO_ITEM : 0);
    if (modo != 1) {
        desenha_telas(&t, 0, 128);
        return;
    }
    desenha_telas(&t, 0, ALTURA_ESTADO);
    if (menu_pasta()) {
        desenha_telas(&t, ALTURA_ESTADO, 128);
        return;
    }
    desenha_telas(&t, ALTURA_ESTADO, TOPO_MENU);
    for (y = TOPO_MENU; y < 128; y += 18)
        desenha_telas(&t, y, y + 18 < 128 ? y + 18 : 128);
}

void tensao_b(unsigned decimos)
{
    tensao_faixas(decimos, 0, 160, 0, 128);
}

/* A caixa da tela MESSAGES (v112): por cima da tela do RX que a previa desenhou antes, como no radio. */
void caixa_b(void)
{
    struct telas t;

    le_telas(&t, 1, 0, 0);
    desenha_telas(&t, CAIXA_Y0, 128);
}
#endif
