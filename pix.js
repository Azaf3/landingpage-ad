/* =========================================================
   Pix "copia e cola" (BR Code) com valor, a partir da chave.
   Padrão EMV do Banco Central. Usado pela página pagar.html
   e pelo painel.
   ========================================================= */
(function(){
  const campo = (id, v) => id + String(v.length).padStart(2, '0') + v;
  const limpa = (s, max) => String(s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[^A-Za-z0-9 ]/g, '').toUpperCase().trim().slice(0, max);
  function crc16(s){
    let c = 0xFFFF;
    for (let i = 0; i < s.length; i++) {
      c ^= s.charCodeAt(i) << 8;
      for (let j = 0; j < 8; j++) c = (c & 0x8000) ? ((c << 1) ^ 0x1021) & 0xFFFF : (c << 1) & 0xFFFF;
    }
    return c.toString(16).toUpperCase().padStart(4, '0');
  }
  function brcode({ chave, nome, cidade, valor, txid }){
    if (!chave) return '';
    const id = (String(txid || '').replace(/[^A-Za-z0-9]/g, '').slice(0, 25)) || '***';
    let p = campo('00', '01') + campo('01', '11')
      + campo('26', campo('00', 'BR.GOV.BCB.PIX') + campo('01', String(chave).trim()))
      + campo('52', '0000') + campo('53', '986')
      + (valor > 0 ? campo('54', (Math.round(valor * 100) / 100).toFixed(2)) : '')
      + campo('58', 'BR') + campo('59', limpa(nome, 25) || 'RECEBEDOR') + campo('60', limpa(cidade, 15) || 'BRASILIA')
      + campo('62', campo('05', id)) + '6304';
    return p + crc16(p);
  }
  window.LivroPix = { brcode, crc16 };
})();
