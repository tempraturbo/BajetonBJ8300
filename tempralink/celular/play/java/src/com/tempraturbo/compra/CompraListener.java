package com.tempraturbo.compra;

/** O que a Compra conta ao app, na thread de interface do Android (ver os EVENTO_ da Compra). */
public interface CompraListener {
    void onCompraEvento(int evento, int codigo, String texto);
}
