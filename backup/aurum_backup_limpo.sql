--
-- PostgreSQL database dump
--

\restrict YkbhbBhMJcKqaiOINIr8icxbiRKQBoTCzlfSRIch6x5y7yXcW8SyhYf3uvzpGYu

-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: public; Type: SCHEMA; Schema: -; Owner: pg_database_owner
--

CREATE SCHEMA public;


ALTER SCHEMA public OWNER TO pg_database_owner;

--
-- Name: SCHEMA public; Type: COMMENT; Schema: -; Owner: pg_database_owner
--

COMMENT ON SCHEMA public IS 'standard public schema';


--
-- Name: transferir_aurum(character varying, character varying, numeric, character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.transferir_aurum(p_origem character varying, p_destino character varying, p_valor numeric, p_descricao character varying DEFAULT 'Transferencia demonstrativa'::character varying) RETURNS text
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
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


ALTER FUNCTION public.transferir_aurum(p_origem character varying, p_destino character varying, p_valor numeric, p_descricao character varying) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: agencia; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.agencia (
    id_agencia integer NOT NULL,
    codigo character varying(4) NOT NULL,
    nome character varying(100) NOT NULL,
    cidade character varying(80) NOT NULL,
    uf character(2) NOT NULL
);


ALTER TABLE public.agencia OWNER TO postgres;

--
-- Name: agencia_id_agencia_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.agencia_id_agencia_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.agencia_id_agencia_seq OWNER TO postgres;

--
-- Name: agencia_id_agencia_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.agencia_id_agencia_seq OWNED BY public.agencia.id_agencia;


--
-- Name: cartao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cartao (
    id_cartao integer NOT NULL,
    id_conta integer NOT NULL,
    id_cliente integer NOT NULL,
    numero_final character(4) NOT NULL,
    bandeira character varying(20) NOT NULL,
    limite_credito numeric(12,2) NOT NULL,
    validade date NOT NULL,
    status character varying(20) DEFAULT 'ATIVO'::character varying NOT NULL,
    CONSTRAINT cartao_limite_credito_check CHECK ((limite_credito >= (0)::numeric)),
    CONSTRAINT cartao_status_check CHECK (((status)::text = ANY ((ARRAY['ATIVO'::character varying, 'BLOQUEADO'::character varying, 'CANCELADO'::character varying])::text[])))
);


ALTER TABLE public.cartao OWNER TO postgres;

--
-- Name: cartao_id_cartao_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cartao_id_cartao_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cartao_id_cartao_seq OWNER TO postgres;

--
-- Name: cartao_id_cartao_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cartao_id_cartao_seq OWNED BY public.cartao.id_cartao;


--
-- Name: categoria_transacao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.categoria_transacao (
    id_categoria integer NOT NULL,
    nome_categoria character varying(50) NOT NULL,
    descricao text
);


ALTER TABLE public.categoria_transacao OWNER TO postgres;

--
-- Name: categoria_transacao_id_categoria_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.categoria_transacao_id_categoria_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.categoria_transacao_id_categoria_seq OWNER TO postgres;

--
-- Name: categoria_transacao_id_categoria_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.categoria_transacao_id_categoria_seq OWNED BY public.categoria_transacao.id_categoria;


--
-- Name: cliente; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.cliente (
    id_cliente integer NOT NULL,
    nome character varying(150) NOT NULL,
    email character varying(150) NOT NULL,
    senha_hash character varying(255) NOT NULL,
    cpf character varying(14) NOT NULL,
    data_nascimento date NOT NULL,
    renda_mensal numeric(12,2),
    data_cadastro timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT cliente_renda_mensal_check CHECK ((renda_mensal >= (0)::numeric))
);


ALTER TABLE public.cliente OWNER TO postgres;

--
-- Name: cliente_id_cliente_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cliente_id_cliente_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cliente_id_cliente_seq OWNER TO postgres;

--
-- Name: cliente_id_cliente_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.cliente_id_cliente_seq OWNED BY public.cliente.id_cliente;


--
-- Name: cliente_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.cliente_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.cliente_id_seq OWNER TO postgres;

--
-- Name: compra_cartao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.compra_cartao (
    id_compra integer NOT NULL,
    id_cartao integer NOT NULL,
    estabelecimento character varying(120) NOT NULL,
    valor numeric(12,2) NOT NULL,
    parcelas integer DEFAULT 1 NOT NULL,
    data_compra timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT compra_cartao_parcelas_check CHECK (((parcelas >= 1) AND (parcelas <= 24))),
    CONSTRAINT compra_cartao_valor_check CHECK ((valor > (0)::numeric))
);


ALTER TABLE public.compra_cartao OWNER TO postgres;

--
-- Name: compra_cartao_id_compra_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.compra_cartao_id_compra_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.compra_cartao_id_compra_seq OWNER TO postgres;

--
-- Name: compra_cartao_id_compra_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.compra_cartao_id_compra_seq OWNED BY public.compra_cartao.id_compra;


--
-- Name: compra_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.compra_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.compra_id_seq OWNER TO postgres;

--
-- Name: conta; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.conta (
    id_conta integer NOT NULL,
    id_agencia integer NOT NULL,
    numero character varying(10) NOT NULL,
    saldo numeric(14,2) DEFAULT 0 NOT NULL,
    data_abertura date DEFAULT CURRENT_DATE NOT NULL,
    status character varying(20) DEFAULT 'ATIVA'::character varying NOT NULL,
    tipo_conta character varying(20) NOT NULL,
    CONSTRAINT conta_status_check CHECK (((status)::text = ANY ((ARRAY['ATIVA'::character varying, 'BLOQUEADA'::character varying, 'ENCERRADA'::character varying])::text[]))),
    CONSTRAINT conta_tipo_conta_check CHECK (((tipo_conta)::text = ANY ((ARRAY['CORRENTE'::character varying, 'POUPANCA'::character varying])::text[])))
);


ALTER TABLE public.conta OWNER TO postgres;

--
-- Name: conta_corrente; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.conta_corrente (
    id_conta integer NOT NULL,
    limite_cheque_especial numeric(12,2) DEFAULT 0 NOT NULL,
    tarifa_mensal numeric(8,2) DEFAULT 0 NOT NULL,
    CONSTRAINT conta_corrente_limite_cheque_especial_check CHECK ((limite_cheque_especial >= (0)::numeric)),
    CONSTRAINT conta_corrente_tarifa_mensal_check CHECK ((tarifa_mensal >= (0)::numeric))
);


ALTER TABLE public.conta_corrente OWNER TO postgres;

--
-- Name: conta_id_conta_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.conta_id_conta_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.conta_id_conta_seq OWNER TO postgres;

--
-- Name: conta_id_conta_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.conta_id_conta_seq OWNED BY public.conta.id_conta;


--
-- Name: conta_poupanca; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.conta_poupanca (
    id_conta integer NOT NULL,
    taxa_rendimento_mensal numeric(5,4) NOT NULL,
    dia_aniversario integer NOT NULL,
    CONSTRAINT conta_poupanca_dia_aniversario_check CHECK (((dia_aniversario >= 1) AND (dia_aniversario <= 28))),
    CONSTRAINT conta_poupanca_taxa_rendimento_mensal_check CHECK ((taxa_rendimento_mensal >= (0)::numeric))
);


ALTER TABLE public.conta_poupanca OWNER TO postgres;

--
-- Name: conta_titular; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.conta_titular (
    id_conta integer NOT NULL,
    id_cliente integer NOT NULL,
    tipo_titular character varying(20) DEFAULT 'PRINCIPAL'::character varying NOT NULL,
    data_vinculo date DEFAULT CURRENT_DATE NOT NULL,
    CONSTRAINT conta_titular_tipo_titular_check CHECK (((tipo_titular)::text = ANY ((ARRAY['PRINCIPAL'::character varying, 'CONJUNTO'::character varying])::text[])))
);


ALTER TABLE public.conta_titular OWNER TO postgres;

--
-- Name: emprestimo; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.emprestimo (
    id_emprestimo integer NOT NULL,
    id_cliente integer NOT NULL,
    id_conta integer NOT NULL,
    valor_contratado numeric(12,2) NOT NULL,
    taxa_juros_mensal numeric(5,4) NOT NULL,
    qtd_parcelas integer NOT NULL,
    data_contratacao date DEFAULT CURRENT_DATE NOT NULL,
    status character varying(20) DEFAULT 'EM_DIA'::character varying NOT NULL,
    CONSTRAINT emprestimo_qtd_parcelas_check CHECK (((qtd_parcelas >= 1) AND (qtd_parcelas <= 120))),
    CONSTRAINT emprestimo_status_check CHECK (((status)::text = ANY ((ARRAY['EM_DIA'::character varying, 'ATRASADO'::character varying, 'QUITADO'::character varying])::text[]))),
    CONSTRAINT emprestimo_taxa_juros_mensal_check CHECK ((taxa_juros_mensal > (0)::numeric)),
    CONSTRAINT emprestimo_valor_contratado_check CHECK ((valor_contratado > (0)::numeric))
);


ALTER TABLE public.emprestimo OWNER TO postgres;

--
-- Name: emprestimo_id_emprestimo_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.emprestimo_id_emprestimo_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.emprestimo_id_emprestimo_seq OWNER TO postgres;

--
-- Name: emprestimo_id_emprestimo_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.emprestimo_id_emprestimo_seq OWNED BY public.emprestimo.id_emprestimo;


--
-- Name: evento_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.evento_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.evento_id_seq OWNER TO postgres;

--
-- Name: parcela_emprestimo; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.parcela_emprestimo (
    id_parcela integer NOT NULL,
    id_emprestimo integer NOT NULL,
    numero_parcela integer NOT NULL,
    valor_parcela numeric(12,2) NOT NULL,
    data_vencimento date NOT NULL,
    data_pagamento date,
    CONSTRAINT parcela_emprestimo_numero_parcela_check CHECK ((numero_parcela >= 1)),
    CONSTRAINT parcela_emprestimo_valor_parcela_check CHECK ((valor_parcela > (0)::numeric))
);


ALTER TABLE public.parcela_emprestimo OWNER TO postgres;

--
-- Name: parcela_emprestimo_id_parcela_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.parcela_emprestimo_id_parcela_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.parcela_emprestimo_id_parcela_seq OWNER TO postgres;

--
-- Name: parcela_emprestimo_id_parcela_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.parcela_emprestimo_id_parcela_seq OWNED BY public.parcela_emprestimo.id_parcela;


--
-- Name: transacao; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.transacao (
    id_transacao integer NOT NULL,
    id_conta integer NOT NULL,
    id_conta_destino integer,
    id_categoria integer,
    tipo character varying(20) NOT NULL,
    valor numeric(14,2) NOT NULL,
    data_hora timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    descricao character varying(200),
    CONSTRAINT transacao_check CHECK ((((tipo)::text <> 'TRANSFERENCIA'::text) OR (id_conta_destino IS NOT NULL))),
    CONSTRAINT transacao_check1 CHECK (((id_conta_destino IS NULL) OR (id_conta_destino <> id_conta))),
    CONSTRAINT transacao_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['DEPOSITO'::character varying, 'SAQUE'::character varying, 'TRANSFERENCIA'::character varying, 'PAGAMENTO'::character varying, 'TARIFA'::character varying])::text[]))),
    CONSTRAINT transacao_valor_check CHECK ((valor > (0)::numeric))
);


ALTER TABLE public.transacao OWNER TO postgres;

--
-- Name: transacao_id_transacao_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.transacao_id_transacao_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transacao_id_transacao_seq OWNER TO postgres;

--
-- Name: transacao_id_transacao_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.transacao_id_transacao_seq OWNED BY public.transacao.id_transacao;


--
-- Name: agencia id_agencia; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.agencia ALTER COLUMN id_agencia SET DEFAULT nextval('public.agencia_id_agencia_seq'::regclass);


--
-- Name: cartao id_cartao; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cartao ALTER COLUMN id_cartao SET DEFAULT nextval('public.cartao_id_cartao_seq'::regclass);


--
-- Name: categoria_transacao id_categoria; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categoria_transacao ALTER COLUMN id_categoria SET DEFAULT nextval('public.categoria_transacao_id_categoria_seq'::regclass);


--
-- Name: cliente id_cliente; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente ALTER COLUMN id_cliente SET DEFAULT nextval('public.cliente_id_cliente_seq'::regclass);


--
-- Name: compra_cartao id_compra; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compra_cartao ALTER COLUMN id_compra SET DEFAULT nextval('public.compra_cartao_id_compra_seq'::regclass);


--
-- Name: conta id_conta; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta ALTER COLUMN id_conta SET DEFAULT nextval('public.conta_id_conta_seq'::regclass);


--
-- Name: emprestimo id_emprestimo; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.emprestimo ALTER COLUMN id_emprestimo SET DEFAULT nextval('public.emprestimo_id_emprestimo_seq'::regclass);


--
-- Name: parcela_emprestimo id_parcela; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parcela_emprestimo ALTER COLUMN id_parcela SET DEFAULT nextval('public.parcela_emprestimo_id_parcela_seq'::regclass);


--
-- Name: transacao id_transacao; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transacao ALTER COLUMN id_transacao SET DEFAULT nextval('public.transacao_id_transacao_seq'::regclass);


--
-- Data for Name: agencia; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.agencia (id_agencia, codigo, nome, cidade, uf) FROM stdin;
1	0001	Agência Centro	São Paulo	SP
2	0002	Agência Paulista	São Paulo	SP
3	0003	Agência São Bernardo	São Bernardo do Campo	SP
4	0004	Agência Campinas	Campinas	SP
\.


--
-- Data for Name: cartao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cartao (id_cartao, id_conta, id_cliente, numero_final, bandeira, limite_credito, validade, status) FROM stdin;
1	1	1	4821	VISA	6000.00	2029-08-31	ATIVO
2	3	2	1190	MASTERCARD	15000.00	2030-02-28	ATIVO
3	4	3	7755	VISA	4500.00	2029-05-31	ATIVO
4	6	4	3021	MASTERCARD	25000.00	2030-09-30	ATIVO
5	7	5	9916	ELO	3000.00	2029-12-31	ATIVO
6	10	7	6402	VISA	9000.00	2030-03-31	BLOQUEADO
7	9	6	5538	MASTERCARD	4000.00	2029-10-31	ATIVO
8	13	10	2284	VISA	1500.00	2031-05-31	ATIVO
9	11	8	8847	ELO	5000.00	2028-03-31	CANCELADO
\.


--
-- Data for Name: categoria_transacao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.categoria_transacao (id_categoria, nome_categoria, descricao) FROM stdin;
1	Salário	Entradas de salário e proventos
2	Alimentação	Mercado, restaurantes e delivery
3	Moradia	Aluguel, condomínio e contas da casa
4	Transporte	Combustível, aplicativos e transporte público
5	Lazer	Cinema, viagens e assinaturas
6	Saúde	Farmácia, consultas e planos
7	Educação	Mensalidades e cursos
8	Investimento	Aplicações e resgates
9	Tarifas	Tarifas bancárias
\.


--
-- Data for Name: cliente; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.cliente (id_cliente, nome, email, senha_hash, cpf, data_nascimento, renda_mensal, data_cadastro) FROM stdin;
1	Ana Beatriz Lima	ana.lima@exemplo.com	$2b$12$hashficticio000000000000000001	000.000.001-01	1992-03-14	8500.00	2024-02-10 09:15:00
2	Bruno Carvalho	bruno.carvalho@exemplo.com	$2b$12$hashficticio000000000000000002	000.000.002-02	1988-07-21	12000.00	2024-02-28 18:40:00
3	Carla Mendes	carla.mendes@exemplo.com	$2b$12$hashficticio000000000000000003	000.000.003-03	1995-11-05	6200.00	2024-06-10 21:05:00
4	Diego Ferreira	diego.ferreira@exemplo.com	$2b$12$hashficticio000000000000000004	000.000.004-04	1985-01-30	15000.00	2024-09-15 14:22:00
5	Eduarda Rocha	eduarda.rocha@exemplo.com	$2b$12$hashficticio000000000000000005	000.000.005-05	1999-04-17	4300.00	2025-01-10 10:00:00
6	Felipe Santos	felipe.santos@exemplo.com	$2b$12$hashficticio000000000000000006	000.000.006-06	1997-08-09	5800.00	2025-02-01 19:30:00
7	Gabriela Alves	gabriela.alves@exemplo.com	$2b$12$hashficticio000000000000000007	000.000.007-07	1990-12-25	9800.00	2025-03-15 08:45:00
8	Henrique Costa	henrique.costa@exemplo.com	$2b$12$hashficticio000000000000000008	000.000.008-08	1983-05-02	7200.00	2024-03-28 16:10:00
9	Isabela Martins	isabela.martins@exemplo.com	$2b$12$hashficticio000000000000000009	000.000.009-09	1994-10-11	\N	2025-07-05 11:25:00
10	João Pedro Nunes	joao.nunes@exemplo.com	$2b$12$hashficticio000000000000000010	000.000.010-10	2001-09-30	3100.00	2026-05-20 20:00:00
11	Karina Duarte	karina.duarte@exemplo.com	$2b$12$hashficticio000000000000000011	000.000.011-11	2003-06-19	2500.00	2026-08-14 13:50:00
12	Lucas Ribeiro	lucas.ribeiro@exemplo.com	$2b$12$hashficticio000000000000000012	000.000.012-12	2004-11-02	\N	2026-10-30 22:15:00
13	Ana Demo	ana.demo@aurum.test	NAO_USAR_SENHA_REAL	111.111.111-11	2000-01-10	3500.00	2026-11-27 04:53:57.220021
14	Bruno Demo	bruno.demo@aurum.test	NAO_USAR_SENHA_REAL	222.222.222-22	2000-02-10	4200.00	2026-11-27 04:53:57.220021
15	Carla Demo	carla.demo@aurum.test	NAO_USAR_SENHA_REAL	333.333.333-33	2000-03-10	2800.00	2026-11-27 04:53:57.220021
\.


--
-- Data for Name: compra_cartao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.compra_cartao (id_compra, id_cartao, estabelecimento, valor, parcelas, data_compra) FROM stdin;
1	1	Livraria Horizonte	189.90	1	2026-10-14 15:20:00
2	1	Eletrônicos Prisma	2400.00	10	2026-10-28 11:05:00
3	1	Restaurante Sabor da Terra	142.80	1	2026-11-08 21:40:00
4	2	Colégio Aurora	1450.00	1	2026-11-12 09:00:00
5	2	Mobiliária Lar Feliz	5400.00	12	2026-09-20 16:30:00
6	2	Supermercado Bom Preço	830.40	1	2026-11-10 18:10:00
7	3	Farmácia Vida	215.60	2	2026-11-03 10:15:00
8	3	Posto Estrada Real	250.00	1	2026-11-09 07:55:00
9	4	Agência Voo Livre	3200.00	6	2026-11-14 18:00:00
10	4	Hotel Praia Azul	4800.00	8	2026-11-14 18:30:00
11	4	Restaurante Mar & Brasa	620.00	1	2026-11-06 20:45:00
12	4	Eletrônicos Prisma	7900.00	12	2026-08-30 13:00:00
13	5	Cinema Central	96.00	1	2026-11-01 19:30:00
14	5	Loja de Roupas Estilo	480.00	3	2026-10-22 17:10:00
15	6	Academia Corpo Ativo	2400.00	12	2026-08-05 08:00:00
16	7	Pet Shop Amigo Fiel	310.00	1	2026-11-11 15:05:00
17	7	Supermercado Bom Preço	590.70	1	2026-11-05 19:00:00
18	8	Loja de Games Pixel	899.00	3	2026-11-15 20:20:00
19	9	Livraria Horizonte	120.00	1	2026-02-10 14:00:00
20	2	Clínica Bem-Estar	680.00	2	2026-10-02 10:00:00
\.


--
-- Data for Name: conta; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.conta (id_conta, id_agencia, numero, saldo, data_abertura, status, tipo_conta) FROM stdin;
1	1	10001-5	16519.60	2024-02-10	ATIVA	CORRENTE
2	1	10002-3	8000.00	2024-03-01	ATIVA	POUPANCA
3	1	10003-1	23500.10	2024-02-28	ATIVA	CORRENTE
4	2	20001-7	10559.80	2024-06-10	ATIVA	CORRENTE
5	2	20002-5	26000.00	2024-09-15	ATIVA	POUPANCA
6	2	20003-2	23760.10	2024-09-15	ATIVA	CORRENTE
7	3	30001-9	6479.40	2025-01-10	ATIVA	CORRENTE
8	3	30002-6	2800.00	2025-02-01	ATIVA	POUPANCA
9	3	30003-4	8980.10	2025-02-01	ATIVA	CORRENTE
10	1	10004-9	18120.10	2025-03-15	ATIVA	CORRENTE
11	2	20004-0	5000.00	2024-03-28	BLOQUEADA	CORRENTE
12	1	10005-7	3850.00	2025-07-05	ATIVA	POUPANCA
13	3	30004-2	5785.10	2026-05-20	ATIVA	CORRENTE
14	2	20005-8	0.00	2026-08-14	ENCERRADA	CORRENTE
15	3	30005-0	0.00	2026-11-10	ATIVA	CORRENTE
18	1	90003-3	300.00	2026-11-27	ATIVA	CORRENTE
16	1	90001-1	900.00	2026-11-27	ATIVA	CORRENTE
17	1	90002-2	850.00	2026-11-27	ATIVA	CORRENTE
\.


--
-- Data for Name: conta_corrente; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.conta_corrente (id_conta, limite_cheque_especial, tarifa_mensal) FROM stdin;
1	2000.00	29.90
3	5000.00	29.90
4	1500.00	19.90
6	8000.00	39.90
7	1000.00	19.90
9	1500.00	19.90
10	3000.00	29.90
11	2000.00	29.90
13	500.00	19.90
14	0.00	0.00
15	300.00	19.90
16	0.00	0.00
17	0.00	0.00
18	0.00	0.00
\.


--
-- Data for Name: conta_poupanca; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.conta_poupanca (id_conta, taxa_rendimento_mensal, dia_aniversario) FROM stdin;
2	0.0050	5
5	0.0050	15
8	0.0045	15
12	0.0050	20
\.


--
-- Data for Name: conta_titular; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.conta_titular (id_conta, id_cliente, tipo_titular, data_vinculo) FROM stdin;
1	1	PRINCIPAL	2024-02-10
2	1	PRINCIPAL	2024-03-01
3	2	PRINCIPAL	2024-02-28
4	3	PRINCIPAL	2024-06-10
5	4	PRINCIPAL	2024-09-15
6	4	PRINCIPAL	2024-09-15
7	5	PRINCIPAL	2025-01-10
8	6	PRINCIPAL	2025-02-01
9	6	PRINCIPAL	2025-02-01
10	7	PRINCIPAL	2025-03-15
11	8	PRINCIPAL	2024-03-28
12	9	PRINCIPAL	2025-07-05
13	10	PRINCIPAL	2026-05-20
14	11	PRINCIPAL	2026-08-14
15	10	PRINCIPAL	2026-11-10
3	3	CONJUNTO	2025-05-20
1	2	CONJUNTO	2025-05-20
16	13	PRINCIPAL	2026-11-27
17	14	PRINCIPAL	2026-11-27
18	15	PRINCIPAL	2026-11-27
\.


--
-- Data for Name: emprestimo; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.emprestimo (id_emprestimo, id_cliente, id_conta, valor_contratado, taxa_juros_mensal, qtd_parcelas, data_contratacao, status) FROM stdin;
1	3	3	30000.00	0.0189	24	2025-11-10	EM_DIA
2	4	6	12000.00	0.0210	12	2026-03-05	EM_DIA
3	6	9	5000.00	0.0175	6	2026-01-15	QUITADO
4	7	10	20000.00	0.0199	36	2026-06-20	EM_DIA
5	8	11	8000.00	0.0230	12	2025-10-01	ATRASADO
6	1	1	15000.00	0.0185	18	2026-04-10	EM_DIA
\.


--
-- Data for Name: parcela_emprestimo; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.parcela_emprestimo (id_parcela, id_emprestimo, numero_parcela, valor_parcela, data_vencimento, data_pagamento) FROM stdin;
1	1	1	1566.44	2025-12-10	2025-12-09
2	1	2	1566.44	2026-01-10	2026-01-08
3	1	3	1566.44	2026-02-10	2026-02-10
4	1	4	1566.44	2026-03-10	2026-03-09
5	1	5	1566.44	2026-04-10	2026-04-08
6	1	6	1566.44	2026-05-10	2026-05-10
7	1	7	1566.44	2026-06-10	2026-06-09
8	1	8	1566.44	2026-07-10	2026-07-08
9	1	9	1566.44	2026-08-10	2026-08-10
10	1	10	1566.44	2026-09-10	2026-09-09
11	1	11	1566.44	2026-10-10	2026-10-08
12	1	12	1566.44	2026-11-10	2026-11-10
13	1	13	1566.44	2026-12-10	\N
14	1	14	1566.44	2027-01-10	\N
15	1	15	1566.44	2027-02-10	\N
16	1	16	1566.44	2027-03-10	\N
17	1	17	1566.44	2027-04-10	\N
18	1	18	1566.44	2027-05-10	\N
19	1	19	1566.44	2027-06-10	\N
20	1	20	1566.44	2027-07-10	\N
21	1	21	1566.44	2027-08-10	\N
22	1	22	1566.44	2027-09-10	\N
23	1	23	1566.44	2027-10-10	\N
24	1	24	1566.44	2027-11-10	\N
25	2	1	1141.70	2026-04-05	2026-04-04
26	2	2	1141.70	2026-05-05	2026-05-03
27	2	3	1141.70	2026-06-05	2026-06-05
28	2	4	1141.70	2026-07-05	2026-07-04
29	2	5	1141.70	2026-08-05	2026-08-03
30	2	6	1141.70	2026-09-05	2026-09-05
31	2	7	1141.70	2026-10-05	2026-10-04
32	2	8	1141.70	2026-11-05	2026-11-03
33	2	9	1141.70	2026-12-05	\N
34	2	10	1141.70	2027-01-05	\N
35	2	11	1141.70	2027-02-05	\N
36	2	12	1141.70	2027-03-05	\N
37	3	1	885.11	2026-02-15	2026-02-14
38	3	2	885.11	2026-03-15	2026-03-13
39	3	3	885.11	2026-04-15	2026-04-15
40	3	4	885.11	2026-05-15	2026-05-14
41	3	5	885.11	2026-06-15	2026-06-13
42	3	6	885.11	2026-07-15	2026-07-15
43	4	1	783.40	2026-07-20	2026-07-19
44	4	2	783.40	2026-08-20	2026-08-18
45	4	3	783.40	2026-09-20	2026-09-20
46	4	4	783.40	2026-10-20	2026-10-19
47	4	5	783.40	2026-11-20	\N
48	4	6	783.40	2026-12-20	\N
49	4	7	783.40	2027-01-20	\N
50	4	8	783.40	2027-02-20	\N
51	4	9	783.40	2027-03-20	\N
52	4	10	783.40	2027-04-20	\N
53	4	11	783.40	2027-05-20	\N
54	4	12	783.40	2027-06-20	\N
55	4	13	783.40	2027-07-20	\N
56	4	14	783.40	2027-08-20	\N
57	4	15	783.40	2027-09-20	\N
58	4	16	783.40	2027-10-20	\N
59	4	17	783.40	2027-11-20	\N
60	4	18	783.40	2027-12-20	\N
61	4	19	783.40	2028-01-20	\N
62	4	20	783.40	2028-02-20	\N
63	4	21	783.40	2028-03-20	\N
64	4	22	783.40	2028-04-20	\N
65	4	23	783.40	2028-05-20	\N
66	4	24	783.40	2028-06-20	\N
67	4	25	783.40	2028-07-20	\N
68	4	26	783.40	2028-08-20	\N
69	4	27	783.40	2028-09-20	\N
70	4	28	783.40	2028-10-20	\N
71	4	29	783.40	2028-11-20	\N
72	4	30	783.40	2028-12-20	\N
73	4	31	783.40	2029-01-20	\N
74	4	32	783.40	2029-02-20	\N
75	4	33	783.40	2029-03-20	\N
76	4	34	783.40	2029-04-20	\N
77	4	35	783.40	2029-05-20	\N
78	4	36	783.40	2029-06-20	\N
79	5	1	770.48	2025-11-01	2025-10-31
80	5	2	770.48	2025-12-01	2025-11-29
81	5	3	770.48	2026-01-01	2026-01-01
82	5	4	770.48	2026-02-01	2026-01-31
83	5	5	770.48	2026-03-01	\N
84	5	6	770.48	2026-04-01	\N
85	5	7	770.48	2026-05-01	\N
86	5	8	770.48	2026-06-01	\N
87	5	9	770.48	2026-07-01	\N
88	5	10	770.48	2026-08-01	\N
89	5	11	770.48	2026-09-01	\N
90	5	12	770.48	2026-10-01	\N
91	6	1	987.38	2026-05-10	2026-05-09
92	6	2	987.38	2026-06-10	2026-06-08
93	6	3	987.38	2026-07-10	2026-07-10
94	6	4	987.38	2026-08-10	2026-08-09
95	6	5	987.38	2026-09-10	2026-09-08
96	6	6	987.38	2026-10-10	2026-10-10
97	6	7	987.38	2026-11-10	2026-11-09
98	6	8	987.38	2026-12-10	\N
99	6	9	987.38	2027-01-10	\N
100	6	10	987.38	2027-02-10	\N
101	6	11	987.38	2027-03-10	\N
102	6	12	987.38	2027-04-10	\N
103	6	13	987.38	2027-05-10	\N
104	6	14	987.38	2027-06-10	\N
105	6	15	987.38	2027-07-10	\N
106	6	16	987.38	2027-08-10	\N
107	6	17	987.38	2027-09-10	\N
108	6	18	987.38	2027-10-10	\N
\.


--
-- Data for Name: transacao; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.transacao (id_transacao, id_conta, id_conta_destino, id_categoria, tipo, valor, data_hora, descricao) FROM stdin;
1	5	\N	8	DEPOSITO	20000.00	2026-08-10 09:00:00	Aporte poupança
2	14	\N	1	DEPOSITO	500.00	2026-08-20 09:00:00	Depósito inicial
3	2	\N	8	DEPOSITO	5000.00	2026-09-01 10:00:00	Aporte inicial poupança
4	1	\N	1	DEPOSITO	8500.00	2026-09-05 08:00:00	Salário setembro
5	3	\N	1	DEPOSITO	12000.00	2026-09-05 08:00:00	Salário setembro
6	11	\N	1	DEPOSITO	7200.00	2026-09-05 08:00:00	Salário setembro
7	11	\N	3	PAGAMENTO	2200.00	2026-09-10 10:00:00	Aluguel setembro
8	8	\N	8	DEPOSITO	2000.00	2026-09-15 09:00:00	Aporte poupança
9	12	\N	8	DEPOSITO	3500.00	2026-09-20 09:00:00	Aporte poupança
10	14	\N	1	SAQUE	500.00	2026-09-20 09:00:00	Saque total para encerramento
11	1	\N	1	DEPOSITO	8500.00	2026-10-05 08:00:00	Salário outubro
12	3	\N	1	DEPOSITO	12000.00	2026-10-05 08:00:00	Salário outubro
13	4	\N	1	DEPOSITO	6200.00	2026-10-05 08:00:00	Salário outubro
14	6	\N	1	DEPOSITO	15000.00	2026-10-05 08:00:00	Salário outubro
15	7	\N	1	DEPOSITO	4300.00	2026-10-05 08:00:00	Salário outubro
16	9	\N	1	DEPOSITO	5800.00	2026-10-05 08:00:00	Salário outubro
17	10	\N	1	DEPOSITO	9800.00	2026-10-05 08:00:00	Salário outubro
18	13	\N	1	DEPOSITO	3100.00	2026-10-05 08:00:00	Salário outubro
19	1	2	8	TRANSFERENCIA	1500.00	2026-10-06 09:00:00	Reserva mensal para poupança
20	3	\N	3	PAGAMENTO	3800.00	2026-10-08 11:00:00	Financiamento imobiliário
21	1	\N	3	PAGAMENTO	2400.00	2026-10-10 10:30:00	Aluguel outubro
22	3	\N	7	PAGAMENTO	1450.00	2026-10-12 15:00:00	Mensalidade escolar
23	5	\N	8	DEPOSITO	3000.00	2026-10-15 09:00:00	Aporte poupança
24	6	5	8	TRANSFERENCIA	3000.00	2026-10-15 09:00:00	Aporte poupança
25	1	\N	2	PAGAMENTO	640.50	2026-10-18 19:20:00	Supermercado
26	3	\N	5	PAGAMENTO	890.00	2026-10-25 21:15:00	Viagem de fim de semana
27	1	\N	9	TARIFA	29.90	2026-11-01 00:05:00	Tarifa mensal de conta
28	3	\N	9	TARIFA	29.90	2026-11-01 00:05:00	Tarifa mensal de conta
29	4	\N	9	TARIFA	19.90	2026-11-01 00:05:00	Tarifa mensal de conta
30	6	\N	9	TARIFA	39.90	2026-11-01 00:05:00	Tarifa mensal de conta
31	7	\N	9	TARIFA	19.90	2026-11-01 00:05:00	Tarifa mensal de conta
32	9	\N	9	TARIFA	19.90	2026-11-01 00:05:00	Tarifa mensal de conta
33	10	\N	9	TARIFA	29.90	2026-11-01 00:05:00	Tarifa mensal de conta
34	1	\N	4	PAGAMENTO	210.00	2026-11-02 07:45:00	Combustível
35	3	4	\N	TRANSFERENCIA	600.00	2026-11-03 14:30:00	Divisão de despesas
36	1	\N	1	DEPOSITO	8500.00	2026-11-05 08:00:00	Salário novembro
37	3	\N	1	DEPOSITO	12000.00	2026-11-05 08:00:00	Salário novembro
38	4	\N	1	DEPOSITO	6200.00	2026-11-05 08:00:00	Salário novembro
39	6	\N	1	DEPOSITO	15000.00	2026-11-05 08:00:00	Salário novembro
40	7	\N	1	DEPOSITO	4300.00	2026-11-05 08:00:00	Salário novembro
41	9	\N	1	DEPOSITO	5800.00	2026-11-05 08:00:00	Salário novembro
42	10	\N	1	DEPOSITO	9800.00	2026-11-05 08:00:00	Salário novembro
43	13	\N	1	DEPOSITO	3100.00	2026-11-05 08:00:00	Salário novembro
44	1	2	8	TRANSFERENCIA	1500.00	2026-11-06 09:00:00	Reserva mensal para poupança
45	9	8	8	TRANSFERENCIA	800.00	2026-11-06 09:00:00	Reserva mensal para poupança
46	4	\N	3	PAGAMENTO	1900.00	2026-11-07 10:00:00	Aluguel novembro
47	7	\N	3	PAGAMENTO	1500.00	2026-11-08 10:00:00	Aluguel novembro
48	9	\N	3	PAGAMENTO	1800.00	2026-11-08 10:00:00	Aluguel novembro
49	3	\N	3	PAGAMENTO	3800.00	2026-11-08 11:00:00	Financiamento imobiliário
50	3	\N	6	PAGAMENTO	480.00	2026-11-09 09:40:00	Plano de saúde
51	10	\N	2	PAGAMENTO	1100.00	2026-11-09 19:00:00	Compras do mês
52	13	\N	4	PAGAMENTO	280.00	2026-11-10 07:30:00	Transporte
53	1	\N	3	PAGAMENTO	2400.00	2026-11-10 10:30:00	Aluguel novembro
54	7	\N	2	PAGAMENTO	410.80	2026-11-10 13:20:00	Restaurante e delivery
55	10	12	\N	TRANSFERENCIA	350.00	2026-11-11 16:00:00	Presente de aniversário
56	4	\N	2	PAGAMENTO	520.30	2026-11-11 20:10:00	Supermercado
57	1	\N	2	SAQUE	300.00	2026-11-12 12:10:00	Saque em caixa eletrônico
58	3	\N	7	PAGAMENTO	1450.00	2026-11-12 15:00:00	Mensalidade escolar
59	7	\N	4	PAGAMENTO	189.90	2026-11-13 08:00:00	Transporte por aplicativo
60	6	\N	5	PAGAMENTO	3200.00	2026-11-14 18:00:00	Passagens aéreas
61	13	\N	5	PAGAMENTO	134.90	2026-11-14 22:00:00	Assinaturas de streaming e jogos
62	16	17	\N	TRANSFERENCIA	100.00	2026-11-27 04:54:53.105207	Teste
63	17	16	\N	TRANSFERENCIA	100.00	2026-11-27 04:54:53.105207	Recebida: Teste
\.


--
-- Name: agencia_id_agencia_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.agencia_id_agencia_seq', 5, true);


--
-- Name: cartao_id_cartao_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cartao_id_cartao_seq', 9, true);


--
-- Name: categoria_transacao_id_categoria_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.categoria_transacao_id_categoria_seq', 9, true);


--
-- Name: cliente_id_cliente_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cliente_id_cliente_seq', 15, true);


--
-- Name: cliente_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.cliente_id_seq', 1, false);


--
-- Name: compra_cartao_id_compra_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.compra_cartao_id_compra_seq', 20, true);


--
-- Name: compra_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.compra_id_seq', 1, false);


--
-- Name: conta_id_conta_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.conta_id_conta_seq', 18, true);


--
-- Name: emprestimo_id_emprestimo_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.emprestimo_id_emprestimo_seq', 6, true);


--
-- Name: evento_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.evento_id_seq', 1, false);


--
-- Name: parcela_emprestimo_id_parcela_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.parcela_emprestimo_id_parcela_seq', 108, true);


--
-- Name: transacao_id_transacao_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.transacao_id_transacao_seq', 63, true);


--
-- Name: agencia agencia_codigo_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.agencia
    ADD CONSTRAINT agencia_codigo_key UNIQUE (codigo);


--
-- Name: agencia agencia_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.agencia
    ADD CONSTRAINT agencia_pkey PRIMARY KEY (id_agencia);


--
-- Name: cartao cartao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cartao
    ADD CONSTRAINT cartao_pkey PRIMARY KEY (id_cartao);


--
-- Name: categoria_transacao categoria_transacao_nome_categoria_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categoria_transacao
    ADD CONSTRAINT categoria_transacao_nome_categoria_key UNIQUE (nome_categoria);


--
-- Name: categoria_transacao categoria_transacao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.categoria_transacao
    ADD CONSTRAINT categoria_transacao_pkey PRIMARY KEY (id_categoria);


--
-- Name: cliente cliente_cpf_key1; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_cpf_key1 UNIQUE (cpf);


--
-- Name: cliente cliente_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_email_key UNIQUE (email);


--
-- Name: cliente cliente_pkey1; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cliente
    ADD CONSTRAINT cliente_pkey1 PRIMARY KEY (id_cliente);


--
-- Name: compra_cartao compra_cartao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compra_cartao
    ADD CONSTRAINT compra_cartao_pkey PRIMARY KEY (id_compra);


--
-- Name: conta_corrente conta_corrente_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_corrente
    ADD CONSTRAINT conta_corrente_pkey PRIMARY KEY (id_conta);


--
-- Name: conta conta_numero_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta
    ADD CONSTRAINT conta_numero_key UNIQUE (numero);


--
-- Name: conta conta_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta
    ADD CONSTRAINT conta_pkey PRIMARY KEY (id_conta);


--
-- Name: conta_poupanca conta_poupanca_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_poupanca
    ADD CONSTRAINT conta_poupanca_pkey PRIMARY KEY (id_conta);


--
-- Name: conta_titular conta_titular_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_titular
    ADD CONSTRAINT conta_titular_pkey PRIMARY KEY (id_conta, id_cliente);


--
-- Name: emprestimo emprestimo_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.emprestimo
    ADD CONSTRAINT emprestimo_pkey PRIMARY KEY (id_emprestimo);


--
-- Name: parcela_emprestimo parcela_emprestimo_id_emprestimo_numero_parcela_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parcela_emprestimo
    ADD CONSTRAINT parcela_emprestimo_id_emprestimo_numero_parcela_key UNIQUE (id_emprestimo, numero_parcela);


--
-- Name: parcela_emprestimo parcela_emprestimo_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parcela_emprestimo
    ADD CONSTRAINT parcela_emprestimo_pkey PRIMARY KEY (id_parcela);


--
-- Name: transacao transacao_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transacao
    ADD CONSTRAINT transacao_pkey PRIMARY KEY (id_transacao);


--
-- Name: cartao cartao_id_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cartao
    ADD CONSTRAINT cartao_id_cliente_fkey FOREIGN KEY (id_cliente) REFERENCES public.cliente(id_cliente) ON DELETE CASCADE;


--
-- Name: cartao cartao_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.cartao
    ADD CONSTRAINT cartao_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE RESTRICT;


--
-- Name: compra_cartao compra_cartao_id_cartao_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.compra_cartao
    ADD CONSTRAINT compra_cartao_id_cartao_fkey FOREIGN KEY (id_cartao) REFERENCES public.cartao(id_cartao) ON DELETE CASCADE;


--
-- Name: conta_corrente conta_corrente_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_corrente
    ADD CONSTRAINT conta_corrente_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE CASCADE;


--
-- Name: conta conta_id_agencia_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta
    ADD CONSTRAINT conta_id_agencia_fkey FOREIGN KEY (id_agencia) REFERENCES public.agencia(id_agencia) ON DELETE RESTRICT;


--
-- Name: conta_poupanca conta_poupanca_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_poupanca
    ADD CONSTRAINT conta_poupanca_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE CASCADE;


--
-- Name: conta_titular conta_titular_id_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_titular
    ADD CONSTRAINT conta_titular_id_cliente_fkey FOREIGN KEY (id_cliente) REFERENCES public.cliente(id_cliente) ON DELETE CASCADE;


--
-- Name: conta_titular conta_titular_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.conta_titular
    ADD CONSTRAINT conta_titular_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE CASCADE;


--
-- Name: emprestimo emprestimo_id_cliente_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.emprestimo
    ADD CONSTRAINT emprestimo_id_cliente_fkey FOREIGN KEY (id_cliente) REFERENCES public.cliente(id_cliente) ON DELETE RESTRICT;


--
-- Name: emprestimo emprestimo_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.emprestimo
    ADD CONSTRAINT emprestimo_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE RESTRICT;


--
-- Name: parcela_emprestimo parcela_emprestimo_id_emprestimo_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.parcela_emprestimo
    ADD CONSTRAINT parcela_emprestimo_id_emprestimo_fkey FOREIGN KEY (id_emprestimo) REFERENCES public.emprestimo(id_emprestimo) ON DELETE CASCADE;


--
-- Name: transacao transacao_id_categoria_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transacao
    ADD CONSTRAINT transacao_id_categoria_fkey FOREIGN KEY (id_categoria) REFERENCES public.categoria_transacao(id_categoria) ON DELETE SET NULL;


--
-- Name: transacao transacao_id_conta_destino_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transacao
    ADD CONSTRAINT transacao_id_conta_destino_fkey FOREIGN KEY (id_conta_destino) REFERENCES public.conta(id_conta) ON DELETE RESTRICT;


--
-- Name: transacao transacao_id_conta_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.transacao
    ADD CONSTRAINT transacao_id_conta_fkey FOREIGN KEY (id_conta) REFERENCES public.conta(id_conta) ON DELETE RESTRICT;


--
-- Name: agencia; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.agencia ENABLE ROW LEVEL SECURITY;

--
-- Name: cartao; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.cartao ENABLE ROW LEVEL SECURITY;

--
-- Name: categoria_transacao; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.categoria_transacao ENABLE ROW LEVEL SECURITY;

--
-- Name: cliente; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.cliente ENABLE ROW LEVEL SECURITY;

--
-- Name: compra_cartao; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.compra_cartao ENABLE ROW LEVEL SECURITY;

--
-- Name: conta; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.conta ENABLE ROW LEVEL SECURITY;

--
-- Name: conta_corrente; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.conta_corrente ENABLE ROW LEVEL SECURITY;

--
-- Name: conta_poupanca; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.conta_poupanca ENABLE ROW LEVEL SECURITY;

--
-- Name: conta_titular; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.conta_titular ENABLE ROW LEVEL SECURITY;

--
-- Name: emprestimo; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.emprestimo ENABLE ROW LEVEL SECURITY;

--
-- Name: parcela_emprestimo; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.parcela_emprestimo ENABLE ROW LEVEL SECURITY;

--
-- Name: transacao; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.transacao ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

\unrestrict YkbhbBhMJcKqaiOINIr8icxbiRKQBoTCzlfSRIch6x5y7yXcW8SyhYf3uvzpGYu

