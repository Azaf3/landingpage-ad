/* =========================================================
   Conexão com o Supabase (Settings > API no painel do Supabase).
   A chave "anon" é pública por natureza: a segurança vem das
   regras RLS do arquivo supabase/schema.sql.
   NUNCA coloque aqui a chave "service_role".

   Com os dois campos vazios, site e painel rodam em modo
   demonstração (dados salvos só no navegador).
   ========================================================= */
window.LIVRO_CONFIG = {
  supabaseUrl: 'https://ookhqypqbtaasmspiiqq.supabase.co',
  supabaseAnonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9va2hxeXBxYnRhYXNtc3BpaXFxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE2NDAzNjAsImV4cCI6MjEwNzIxNjM2MH0.jrYzqd5XOd15CqjVaAWTzWaagoYWLqolN6vynfRZE00'
};
