-- Aurum Bank - Supabase / PostgreSQL: ambiente demonstrativo
-- Execute este arquivo no SQL Editor do Supabase em um projeto de TESTE.
-- Os dados sao ficticios. Este prototipo nao e um banco real.

-- Contas demonstrativas (os clientes/contas existentes podem ser preservados).
INSERT INTO cliente (nome,email,senha_hash,cpf,data_nascimento,renda_mensal)
VALUES
 ('Ana Demo','ana.demo@aurum.test','NAO_USAR_SENHA_REAL','111.111.111-11','2000-01-10',3500),
 ('Bruno Demo','bruno.demo@aurum.test','NAO_USAR_SENHA_REAL','222.222.222-22','2000-02-10',4200),
 ('Carla Demo','carla.demo@aurum.test','NAO_USAR_SENHA_REAL','333.333.333-33','2000-03-10',2800)
ON CONFLICT (email) DO NOTHING;

-- A agencia 0001 deve existir. Se nao existir, cria uma agencia demonstrativa.
INSERT INTO agencia(codigo,nome,cidade,uf)
VALUES ('0001','Agencia Demo','Sao Bernardo do Campo','SP')
ON CONFLICT (codigo) DO NOTHING;

INSERT INTO conta(id_agencia,numero,saldo,tipo_conta)
SELECT id_agencia,'90001-1',1000,'CORRENTE' FROM agencia WHERE codigo='0001'
ON CONFLICT (numero) DO NOTHING;
INSERT INTO conta(id_agencia,numero,saldo,tipo_conta)
SELECT id_agencia,'90002-2',750,'CORRENTE' FROM agencia WHERE codigo='0001'
ON CONFLICT (numero) DO NOTHING;
INSERT INTO conta(id_agencia,numero,saldo,tipo_conta)
SELECT id_agencia,'90003-3',300,'CORRENTE' FROM agencia WHERE codigo='0001'
ON CONFLICT (numero) DO NOTHING;

INSERT INTO conta_corrente(id_conta,limite_cheque_especial,tarifa_mensal)
SELECT id_conta,0,0 FROM conta WHERE numero IN ('90001-1','90002-2','90003-3')
ON CONFLICT (id_conta) DO NOTHING;

INSERT INTO conta_titular(id_conta,id_cliente,tipo_titular)
SELECT c.id_conta,cl.id_cliente,'PRINCIPAL'
FROM (VALUES ('90001-1','ana.demo@aurum.test'),('90002-2','bruno.demo@aurum.test'),('90003-3','carla.demo@aurum.test')) v(numero,email)
JOIN conta c ON c.numero=v.numero JOIN cliente cl ON cl.email=v.email
ON CONFLICT (id_conta,id_cliente) DO NOTHING;

-- Funcao transacional: debita origem e credita destino, registrando duas linhas de extrato.
CREATE OR REPLACE FUNCTION transferir_aurum(p_origem varchar, p_destino varchar, p_valor numeric, p_descricao varchar DEFAULT 'Transferencia demonstrativa')
RETURNS text LANGUAGE plpgsql SET search_path=public AS $$
DECLARE v_origem int; v_destino int; v_saldo numeric;
BEGIN
 IF p_valor IS NULL OR p_valor <= 0 THEN RAISE EXCEPTION 'Valor deve ser maior que zero.'; END IF;
 IF p_origem = p_destino THEN RAISE EXCEPTION 'Origem e destino devem ser contas diferentes.'; END IF;
 SELECT id_conta INTO v_origem FROM conta WHERE numero=p_origem AND status='ATIVA';
 SELECT id_conta INTO v_destino FROM conta WHERE numero=p_destino AND status='ATIVA';
 IF v_origem IS NULL OR v_destino IS NULL THEN RAISE EXCEPTION 'Conta nao encontrada ou inativa.'; END IF;
 -- Lock em ordem consistente para reduzir risco de deadlock.
 PERFORM 1 FROM conta WHERE id_conta IN (v_origem,v_destino) ORDER BY id_conta FOR UPDATE;
 SELECT saldo INTO v_saldo FROM conta WHERE id_conta=v_origem;
 IF v_saldo < p_valor THEN RAISE EXCEPTION 'Saldo insuficiente. Saldo atual: %',v_saldo; END IF;
 UPDATE conta SET saldo=saldo-p_valor WHERE id_conta=v_origem;
 UPDATE conta SET saldo=saldo+p_valor WHERE id_conta=v_destino;
 INSERT INTO transacao(id_conta,id_conta_destino,tipo,valor,descricao)
 VALUES (v_origem,v_destino,'TRANSFERENCIA',p_valor,COALESCE(p_descricao,'Transferencia demonstrativa'));
 INSERT INTO transacao(id_conta,id_conta_destino,tipo,valor,descricao)
 VALUES (v_destino,v_origem,'TRANSFERENCIA',p_valor,'Recebida: '||COALESCE(p_descricao,'Transferencia demonstrativa'));
 RETURN 'Transferencia realizada: '||p_valor||' de '||p_origem||' para '||p_destino;
END; $$;

-- Consulta simples para visualizar as contas de demonstração.
SELECT c.numero,cl.nome,c.saldo,c.status
FROM conta c JOIN conta_titular ct ON ct.id_conta=c.id_conta JOIN cliente cl ON cl.id_cliente=ct.id_cliente
WHERE c.numero IN ('90001-1','90002-2','90003-3') ORDER BY c.numero;
