-- Aurum Bank: testes curtos para demonstracao ao professor
-- 1) Ver saldo antes
SELECT numero,saldo FROM conta WHERE numero IN ('90001-1','90002-2','90003-3') ORDER BY numero;

-- 2) Transferencia normal: Ana envia R$ 100 para Bruno (espera-se sucesso)
SELECT transferir_aurum('90001-1','90002-2',100,'Teste transferencia Ana para Bruno');

-- 3) Ver saldo depois: origem -100, destino +100
SELECT numero,saldo FROM conta WHERE numero IN ('90001-1','90002-2','90003-3') ORDER BY numero;

-- 4) Extrato das contas demonstrativas
SELECT c.numero,t.tipo,t.valor,t.data_hora,t.descricao
FROM transacao t JOIN conta c ON c.id_conta=t.id_conta
WHERE c.numero IN ('90001-1','90002-2','90003-3') ORDER BY t.data_hora DESC;

-- 5) Teste de saldo insuficiente (espera-se erro; rode separadamente)
-- SELECT transferir_aurum('90003-3','90001-1',9999,'Teste saldo insuficiente');

-- 6) Teste de valor zero/invalido (espera-se erro; rode separadamente)
-- SELECT transferir_aurum('90001-1','90002-2',0,'Teste valor invalido');

-- 7) Teste de transferir para a propria conta (espera-se erro; rode separadamente)
-- SELECT transferir_aurum('90001-1','90001-1',10,'Teste mesma conta');

-- 8) Teste de transferencia bem-sucedida inversa
SELECT transferir_aurum('90002-2','90003-3',50,'Teste Bruno para Carla');
SELECT numero,saldo FROM conta WHERE numero IN ('90001-1','90002-2','90003-3') ORDER BY numero;
