# Aurum Bank no Supabase - demonstracao escolar

> Use apenas um projeto Supabase de testes e valores ficticios. Isto e um prototipo didatico, nao um banco real.

## O que e o Supabase aqui
O Supabase oferece um banco PostgreSQL gerenciado na nuvem. O Aurum Bank usa os mesmos comandos SQL do PostgreSQL; o que muda e onde o banco roda e como voce o acessa (pelo **SQL Editor** do painel, sem instalar nada).

## Preparacao
0. Crie (ou abra) um projeto Supabase **de teste**. Anote a senha do banco.
1. Abra o projeto Supabase e entre no **SQL Editor**.
2. Execute, em ordem, os scripts `sql/01_script_ddl.sql` e `sql/01b_carga_dados.sql` do projeto original para criar estrutura e carga original (opcional para demonstrar as demais tabelas).
3. Execute `supabase/01_setup_demo.sql`. Este script prepara 3 clientes e contas ficticias (90001-1, 90002-2, 90003-3), e cria a funcao de transferencia.
4. Para repetir o teste de transferencias, use `supabase/02_testes_facil.sql`.

## Teste principal (demonstracao)
- Antes: consulta saldo das contas 90001-1, 90002-2 e 90003-3.
- Execute: `SELECT transferir_aurum('90001-1','90002-2',100,'Teste');`
- Depois: consulte os saldos; Ana deve ter -R$100 em relacao ao saldo anterior e Bruno +R$100.
- Consulte `transacao` para demonstrar os dois registros de extrato.

## Testes negativos (execute um de cada vez)
- Saldo insuficiente: `SELECT transferir_aurum('90003-3','90001-1',9999,'Teste');`
- Valor zero: `SELECT transferir_aurum('90001-1','90002-2',0,'Teste');`
- Mesma conta: `SELECT transferir_aurum('90001-1','90001-1',10,'Teste');`
Cada comando deve retornar uma mensagem de erro e nao efetuar a transferencia.

## Nota de seguranca
A funcao e um exemplo SQL didatico. Para um aplicativo publico, seria necessario integrar autenticação Supabase, autorizacao por usuario, RLS, limites, idempotencia, auditoria e uma arquitetura revisada. Nao exponha a funcao como API publica sem controles.
