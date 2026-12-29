/* As mensagens de Morse e de APRS do Tempra Link pelo Bluetooth (morse_ble.c). O envio e do Hazok652 (PR 6); a conversa e
 * o APRS, da v210 (docs/engenharia-reversa.md, secao 72). */
#ifndef MORSE_BLE_H
#define MORSE_BLE_H

/* No ESTADO_MSG (mensagem.c): a mensagem do app no ar; e a que acabou de sair, do app ou da caixa, a guardar. */
#define BLE_MORSE_TX 'n'
#define GUARDA_MORSE 'G'
#define GUARDA_APRS  'H'
#define GUARDA(e)    ((e) == GUARDA_MORSE || (e) == GUARDA_APRS)

#define BLE_TO_SIZE    9u               /* o TO do APRS, com espacos no fim, vai antes do texto */
#define BLE_TEXT_SIZE  37u
#define BLE_MORSE_SIZE (BLE_TO_SIZE + BLE_TEXT_SIZE)

/* O pedido da conversa: a tela MESSAGES do Morse (senao, a do APRS), abri-la, fecha-la, e o historico desde o comeco. O
 * estado que volta: a tela aberta e a do Morse, ela esta aberta, uma mensagem esta chegando, o historico nao e nosso, e,
 * com a tela fechada, ela se abre sozinha daqui a pouco (a VOLTA do mensagem.c). */
enum { CHAT_MORSE = 1, CHAT_ABRE = 2, CHAT_FECHA = 4, CHAT_TUDO = 8, CHAT_PEDIDO = 128 };
enum { CHAT_ABERTA = 2, CHAT_CHEGANDO = 4, CHAT_SEM_HISTORICO = 8, CHAT_VOLTA = 16 };

void ble_morse_init(void);
void ble_morse_reset(void);
void ble_morse_receive(const volatile unsigned char *frame);
unsigned ble_morse_char(unsigned c);
unsigned ble_morse_ready(unsigned chegando);
unsigned ble_morse_start(void);
unsigned ble_morse_stop(void);
unsigned ble_morse_aprs(void);
const char *ble_morse_text(unsigned *length);
void ble_morse_done(unsigned sent);
void ble_morse_saved(void);
void chat_recebe(const volatile unsigned char *quadro);
unsigned chat_pedido(void);
void chat_estado(unsigned estado, unsigned geracao, unsigned lugar);
void chat_manda(unsigned registro, unsigned geracao, unsigned lugar);
unsigned aprs_numera(void);             /* mensagem.c: o numero da mensagem anda; 0 sem o indicativo */

#endif
