-- =====================================================================
-- MIGRACAO NO BANCO JA EXISTENTE - NAO TEM DROP DATABASE / DELETE
-- Rode se voce JA executou o script original e possui dados no Workbench.
-- Faca backup antes de alterar procedures. Reexecutavel.
-- Nao remove linhas historicas de gerente/funcionaria ligadas a vendas.
-- Eles serao DESATIVADOS; login e estoque so admitem a dona.
-- =====================================================================
USE BD_JOALHERIA;

UPDATE USUARIO_01 SET A01_ativo=FALSE WHERE A01_perfil<>'DONA';
INSERT INTO USUARIO_01(A01_nome,A01_login,A01_senha,A01_perfil,A01_ativo)
SELECT 'Dona Joalheria','dona',SHA2('123456',256),'DONA',TRUE
WHERE NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_login='dona');
UPDATE USUARIO_01 SET A01_ativo=TRUE WHERE A01_login='dona' AND A01_perfil='DONA';
-- OBS: Nao muda senha existente da dona para nao causar perda de acesso.
-- O CHECK historico segue permitindo perfis antigos SOMENTE para reter registros.

DROP PROCEDURE IF EXISTS PROC_LOGIN_USUARIO;
DROP PROCEDURE IF EXISTS PROC_ENTRADA_ESTOQUE;
DROP PROCEDURE IF EXISTS PROC_SAIDA_ESTOQUE;
DROP PROCEDURE IF EXISTS PROC_INS_USUARIO;
DROP PROCEDURE IF EXISTS PROC_SEL_USUARIO;
DROP PROCEDURE IF EXISTS PROC_UPD_USUARIO;
DROP PROCEDURE IF EXISTS PROC_DEL_USUARIO;
DROP PROCEDURE IF EXISTS PROC_TROCAR_SENHA_DONA;
DROP PROCEDURE IF EXISTS PROC_INS_VENDA;
DROP PROCEDURE IF EXISTS PROC_INS_NOTA_FISCAL;
DROP PROCEDURE IF EXISTS PROC_INS_FORNECEDOR;
DROP PROCEDURE IF EXISTS PROC_SEL_FORNECEDOR;
DROP PROCEDURE IF EXISTS PROC_BUSCA_FORNECEDOR;
DROP PROCEDURE IF EXISTS PROC_UPD_FORNECEDOR;
DROP PROCEDURE IF EXISTS PROC_DEL_FORNECEDOR;

DELIMITER $$
CREATE PROCEDURE PROC_LOGIN_USUARIO(IN P_login VARCHAR(80), IN P_senha VARCHAR(255))
BEGIN
 SELECT A01_codigo,A01_nome,A01_login,A01_perfil,A01_ativo FROM USUARIO_01
 WHERE A01_login=P_login AND A01_senha=SHA2(P_senha,256) AND A01_perfil='DONA' AND A01_ativo=TRUE;
END $$
CREATE PROCEDURE PROC_ENTRADA_ESTOQUE(IN P_produto INT,IN P_usuario INT,IN P_quantidade INT,IN P_observacao VARCHAR(255),IN P_fornecedor INT)
BEGIN
 IF P_quantidade IS NULL OR P_quantidade<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantidade deve ser maior que zero'; END IF;
 IF P_fornecedor IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fornecedor obrigatorio para entrada'; END IF;
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode alterar estoque'; END IF;
 IF NOT EXISTS(SELECT 1 FROM FORNECEDOR_11 WHERE A11_codigo=P_fornecedor AND A11_ativo=TRUE)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fornecedor inexistente ou inativo'; END IF;
 UPDATE PRODUTO_05 SET A05_quantidade_estoque=A05_quantidade_estoque+P_quantidade WHERE A05_codigo=P_produto AND A05_ativo=TRUE;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Produto inexistente ou inativo'; END IF;
 INSERT INTO MOVIMENTACAO_ESTOQUE_09(A09_tipo,A09_quantidade,A09_observacao,A05_codigo,A01_codigo,A11_codigo)
 VALUES('ENTRADA',P_quantidade,P_observacao,P_produto,P_usuario,P_fornecedor);
END $$
CREATE PROCEDURE PROC_SAIDA_ESTOQUE(IN P_produto INT,IN P_usuario INT,IN P_quantidade INT,IN P_observacao VARCHAR(255))
BEGIN
 IF P_quantidade IS NULL OR P_quantidade<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantidade deve ser maior que zero'; END IF;
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode alterar estoque'; END IF;
 UPDATE PRODUTO_05 SET A05_quantidade_estoque=A05_quantidade_estoque-P_quantidade
 WHERE A05_codigo=P_produto AND A05_ativo=TRUE AND A05_quantidade_estoque>=P_quantidade;
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Estoque insuficiente ou produto inativo'; END IF;
 INSERT INTO MOVIMENTACAO_ESTOQUE_09(A09_tipo,A09_quantidade,A09_observacao,A05_codigo,A01_codigo) VALUES('SAIDA',P_quantidade,P_observacao,P_produto,P_usuario);
END $$
CREATE PROCEDURE PROC_INS_USUARIO(IN P_nome VARCHAR(100),IN P_login VARCHAR(80),IN P_senha VARCHAR(255),IN P_perfil VARCHAR(20))
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cadastro de usuarios desabilitado: somente a dona'; END $$
CREATE PROCEDURE PROC_SEL_USUARIO()
BEGIN SELECT A01_codigo,A01_nome,A01_login,A01_perfil,A01_ativo FROM USUARIO_01 WHERE A01_perfil='DONA' ORDER BY A01_nome; END $$
CREATE PROCEDURE PROC_UPD_USUARIO(IN P_codigo INT,IN P_nome VARCHAR(100),IN P_login VARCHAR(80),IN P_perfil VARCHAR(20),IN P_ativo BOOLEAN)
BEGIN
 IF P_perfil<>'DONA' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Perfil nao permitido'; END IF;
 UPDATE USUARIO_01 SET A01_nome=P_nome,A01_login=P_login,A01_ativo=P_ativo WHERE A01_codigo=P_codigo AND A01_perfil='DONA';
END $$
CREATE PROCEDURE PROC_DEL_USUARIO(IN P_codigo INT)
BEGIN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Desativacao da proprietaria nao permitida'; END $$
CREATE PROCEDURE PROC_TROCAR_SENHA_DONA(IN P_codigo INT,IN P_senha_atual VARCHAR(255),IN P_nova_senha VARCHAR(255))
BEGIN
 IF CHAR_LENGTH(P_nova_senha)<8 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Senha nova muito curta'; END IF;
 UPDATE USUARIO_01 SET A01_senha=SHA2(P_nova_senha,256) WHERE A01_codigo=P_codigo AND A01_perfil='DONA' AND A01_ativo=TRUE AND A01_senha=SHA2(P_senha_atual,256);
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Senha atual incorreta'; END IF;
END $$
CREATE PROCEDURE PROC_INS_VENDA(IN P_cliente INT,IN P_usuario INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_perfil='DONA' AND A01_ativo=TRUE) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Usuario sem permissao'; END IF;
 IF NOT EXISTS(SELECT 1 FROM CLIENTE_06 WHERE A06_codigo=P_cliente AND A06_ativo=TRUE) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cliente nao existe ou inativo'; END IF;
 INSERT INTO VENDA_07(A06_codigo,A01_codigo) VALUES(P_cliente,P_usuario);
END $$
CREATE PROCEDURE PROC_INS_NOTA_FISCAL(IN P_venda INT)
BEGIN
 DECLARE V_total DECIMAL(10,2) DEFAULT NULL; DECLARE V_numero VARCHAR(50);
 SELECT A07_valor_total INTO V_total FROM VENDA_07 WHERE A07_codigo=P_venda;
 IF V_total IS NULL OR V_total<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Venda inexistente ou sem itens'; END IF;
 SET V_numero=CONCAT('NF-',DATE_FORMAT(NOW(),'%Y%m%d'),'-',LPAD(P_venda,6,'0'));
 INSERT INTO NOTA_FISCAL_10(A10_numero,A10_valor_total,A07_codigo) VALUES(V_numero,V_total,P_venda);
END $$
CREATE PROCEDURE PROC_INS_FORNECEDOR(IN P_nome VARCHAR(150),IN P_cnpj VARCHAR(14),IN P_telefone VARCHAR(11),IN P_email VARCHAR(100),IN P_endereco VARCHAR(255))
BEGIN
 INSERT INTO FORNECEDOR_11(A11_nome,A11_cnpj,A11_telefone,A11_email,A11_endereco)
 VALUES(P_nome,P_cnpj,P_telefone,P_email,P_endereco);
END $$
CREATE PROCEDURE PROC_SEL_FORNECEDOR()
BEGIN
 SELECT A11_codigo,A11_nome,A11_cnpj,A11_telefone,A11_email,A11_endereco,A11_ativo
 FROM FORNECEDOR_11 ORDER BY A11_nome;
END $$
CREATE PROCEDURE PROC_BUSCA_FORNECEDOR(IN P_busca VARCHAR(100))
BEGIN
 SELECT A11_codigo,A11_nome,A11_cnpj,A11_telefone,A11_email,A11_endereco,A11_ativo
 FROM FORNECEDOR_11
 WHERE A11_ativo=TRUE AND (A11_nome LIKE CONCAT('%',P_busca,'%') OR A11_cnpj LIKE CONCAT('%',P_busca,'%'))
 ORDER BY A11_nome;
END $$
CREATE PROCEDURE PROC_UPD_FORNECEDOR(IN P_codigo INT,IN P_nome VARCHAR(150),IN P_cnpj VARCHAR(14),IN P_telefone VARCHAR(11),IN P_email VARCHAR(100),IN P_endereco VARCHAR(255),IN P_ativo BOOLEAN)
BEGIN
 UPDATE FORNECEDOR_11 SET A11_nome=P_nome,A11_cnpj=P_cnpj,A11_telefone=P_telefone,A11_email=P_email,A11_endereco=P_endereco,A11_ativo=P_ativo
 WHERE A11_codigo=P_codigo;
END $$
CREATE PROCEDURE PROC_DEL_FORNECEDOR(IN P_codigo INT)
BEGIN UPDATE FORNECEDOR_11 SET A11_ativo=FALSE WHERE A11_codigo=P_codigo; END $$
DELIMITER ;

CREATE TABLE IF NOT EXISTS COMPRA_12 (
 A12_codigo INT AUTO_INCREMENT PRIMARY KEY,
 A12_data_pedido DATE NOT NULL,
 A12_prazo_entrega DATE NOT NULL,
 A12_data_entrega DATE NULL,
 A12_quantidade INT NOT NULL,
 A12_status VARCHAR(20) NOT NULL DEFAULT 'PENDENTE',
 A12_observacao VARCHAR(255),
 A11_codigo INT NOT NULL,
 A05_codigo INT NOT NULL,
 A01_codigo INT NOT NULL,
 CONSTRAINT CHK_A12_QUANTIDADE CHECK(A12_quantidade>0),
 CONSTRAINT CHK_A12_STATUS CHECK(A12_status IN ('PENDENTE','ENTREGUE','CANCELADA')),
 CONSTRAINT CHK_A12_PRAZO CHECK(A12_prazo_entrega>=A12_data_pedido),
 CONSTRAINT CHK_A12_ENTREGA CHECK(
   (A12_status='ENTREGUE' AND A12_data_entrega IS NOT NULL AND A12_data_entrega>=A12_data_pedido)
   OR (A12_status<>'ENTREGUE' AND A12_data_entrega IS NULL)),
 CONSTRAINT FK_COMPRA_FORNECEDOR FOREIGN KEY(A11_codigo) REFERENCES FORNECEDOR_11(A11_codigo),
 CONSTRAINT FK_COMPRA_PRODUTO FOREIGN KEY(A05_codigo) REFERENCES PRODUTO_05(A05_codigo),
 CONSTRAINT FK_COMPRA_USUARIO FOREIGN KEY(A01_codigo) REFERENCES USUARIO_01(A01_codigo)
);

DROP PROCEDURE IF EXISTS PROC_INS_COMPRA;
DROP PROCEDURE IF EXISTS PROC_SEL_COMPRA;
DROP PROCEDURE IF EXISTS PROC_RECEBER_COMPRA;
DROP PROCEDURE IF EXISTS PROC_CANCELAR_COMPRA;

DELIMITER $$
CREATE PROCEDURE PROC_INS_COMPRA(IN P_fornecedor INT,IN P_produto INT,IN P_usuario INT,IN P_quantidade INT,IN P_data_pedido DATE,IN P_prazo DATE,IN P_observacao VARCHAR(255))
BEGIN
 IF P_quantidade IS NULL OR P_quantidade<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantidade deve ser maior que zero'; END IF;
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode registrar compras'; END IF;
 IF NOT EXISTS(SELECT 1 FROM FORNECEDOR_11 WHERE A11_codigo=P_fornecedor AND A11_ativo=TRUE)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fornecedor inexistente ou inativo'; END IF;
 IF NOT EXISTS(SELECT 1 FROM PRODUTO_05 WHERE A05_codigo=P_produto AND A05_ativo=TRUE)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Produto inexistente ou inativo'; END IF;
 IF P_data_pedido IS NULL OR P_prazo IS NULL OR P_prazo<P_data_pedido
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Prazo de entrega anterior a data do pedido'; END IF;
 INSERT INTO COMPRA_12(A12_data_pedido,A12_prazo_entrega,A12_quantidade,A12_observacao,A11_codigo,A05_codigo,A01_codigo)
 VALUES(P_data_pedido,P_prazo,P_quantidade,P_observacao,P_fornecedor,P_produto,P_usuario);
END $$

CREATE PROCEDURE PROC_SEL_COMPRA(IN P_fornecedor INT)
BEGIN
 SELECT C.A12_codigo codigo,
 DATE_FORMAT(C.A12_data_pedido,'%d/%m/%Y') data_pedido_br,
 DATE_FORMAT(C.A12_prazo_entrega,'%d/%m/%Y') prazo_br,
 DATE_FORMAT(C.A12_data_entrega,'%d/%m/%Y') entrega_br,
 C.A12_quantidade quantidade,C.A12_status status,C.A12_observacao observacao,
 F.A11_codigo fornecedor_codigo,F.A11_nome fornecedor,P.A05_nome produto,
 CASE WHEN C.A12_status='ENTREGUE' THEN DATEDIFF(C.A12_data_entrega,C.A12_prazo_entrega)
      WHEN C.A12_status='PENDENTE' THEN DATEDIFF(CURDATE(),C.A12_prazo_entrega) END dias
 FROM COMPRA_12 C JOIN FORNECEDOR_11 F ON F.A11_codigo=C.A11_codigo JOIN PRODUTO_05 P ON P.A05_codigo=C.A05_codigo
 WHERE P_fornecedor IS NULL OR C.A11_codigo=P_fornecedor
 ORDER BY C.A12_data_pedido DESC,C.A12_codigo DESC;
END $$

CREATE PROCEDURE PROC_RECEBER_COMPRA(IN P_codigo INT,IN P_usuario INT,IN P_data_entrega DATE)
BEGIN
 DECLARE V_status VARCHAR(20) DEFAULT NULL;
 DECLARE V_pedido DATE;
 DECLARE V_produto INT;
 DECLARE V_fornecedor INT;
 DECLARE V_quantidade INT;
 SELECT A12_status,A12_data_pedido,A05_codigo,A11_codigo,A12_quantidade
 INTO V_status,V_pedido,V_produto,V_fornecedor,V_quantidade
 FROM COMPRA_12 WHERE A12_codigo=P_codigo FOR UPDATE;
 IF V_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra nao encontrada'; END IF;
 IF V_status<>'PENDENTE' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra ja recebida ou cancelada'; END IF;
 IF P_data_entrega IS NULL OR P_data_entrega<V_pedido OR P_data_entrega>CURDATE()
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Data de entrega invalida: use entre a data do pedido e hoje'; END IF;
 CALL PROC_ENTRADA_ESTOQUE(V_produto,P_usuario,V_quantidade,CONCAT('Compra #',P_codigo),V_fornecedor);
 UPDATE COMPRA_12 SET A12_status='ENTREGUE',A12_data_entrega=P_data_entrega WHERE A12_codigo=P_codigo AND A12_status='PENDENTE';
END $$

CREATE PROCEDURE PROC_CANCELAR_COMPRA(IN P_codigo INT,IN P_usuario INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode cancelar compras'; END IF;
 UPDATE COMPRA_12 SET A12_status='CANCELADA' WHERE A12_codigo=P_codigo AND A12_status='PENDENTE';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra ja recebida ou cancelada'; END IF;
END $$
DELIMITER ;

SET @existe := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='PRODUTO_05' AND COLUMN_NAME='A05_custo');
SET @sql := IF(@existe=0,'ALTER TABLE PRODUTO_05 ADD COLUMN A05_custo DECIMAL(10,2) NULL','SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @existe := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='ITEM_VENDA_08' AND COLUMN_NAME='A08_custo_unitario');
SET @sql := IF(@existe=0,'ALTER TABLE ITEM_VENDA_08 ADD COLUMN A08_custo_unitario DECIMAL(10,2) NULL','SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

SET @existe := (SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='COMPRA_12' AND COLUMN_NAME='A12_valor_unitario');
SET @sql := IF(@existe=0,'ALTER TABLE COMPRA_12 ADD COLUMN A12_valor_unitario DECIMAL(10,2) NULL','SELECT 1');
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

CREATE TABLE IF NOT EXISTS CONTA_PAGAR_13 (
 A13_codigo INT AUTO_INCREMENT PRIMARY KEY,
 A13_descricao VARCHAR(150) NOT NULL,
 A13_valor DECIMAL(10,2) NOT NULL,
 A13_vencimento DATE NOT NULL,
 A13_data_pagamento DATE NULL,
 A13_status VARCHAR(10) NOT NULL DEFAULT 'ABERTA',
 A12_codigo INT NOT NULL UNIQUE,
 INDEX IDX_A13_STATUS_VENCIMENTO (A13_status,A13_vencimento),
 CONSTRAINT CHK_A13_VALOR CHECK(A13_valor>0),
 CONSTRAINT CHK_A13_STATUS CHECK(A13_status IN ('ABERTA','PAGA','CANCELADA')),
 CONSTRAINT CHK_A13_PAGAMENTO CHECK(
   (A13_status='PAGA' AND A13_data_pagamento IS NOT NULL)
   OR (A13_status<>'PAGA' AND A13_data_pagamento IS NULL)),
 CONSTRAINT FK_CONTA_PAGAR_COMPRA FOREIGN KEY(A12_codigo) REFERENCES COMPRA_12(A12_codigo)
);

DROP PROCEDURE IF EXISTS PROC_INS_PRODUTO;
DROP PROCEDURE IF EXISTS PROC_UPD_PRODUTO;
DROP PROCEDURE IF EXISTS PROC_SEL_PRODUTO;
DROP PROCEDURE IF EXISTS PROC_INS_ITEM_VENDA;
DROP PROCEDURE IF EXISTS PROC_INS_COMPRA;
DROP PROCEDURE IF EXISTS PROC_SEL_COMPRA;
DROP PROCEDURE IF EXISTS PROC_RECEBER_COMPRA;
DROP PROCEDURE IF EXISTS PROC_CANCELAR_COMPRA;
DROP PROCEDURE IF EXISTS PROC_SEL_CONTA_PAGAR;
DROP PROCEDURE IF EXISTS PROC_BAIXAR_CONTA_PAGAR;

DELIMITER $$

CREATE PROCEDURE PROC_INS_PRODUTO(IN P_sku VARCHAR(30),IN P_nome VARCHAR(100),IN P_descricao VARCHAR(255),IN P_preco DECIMAL(10,2),IN P_tamanho VARCHAR(20),IN P_peso_gramas DECIMAL(10,2),IN P_categoria INT,IN P_material INT,IN P_pedra INT,IN P_custo DECIMAL(10,2))
BEGIN
 IF P_custo IS NOT NULL AND P_custo<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Custo deve ser maior que zero'; END IF;
 INSERT INTO PRODUTO_05(A05_sku,A05_nome,A05_descricao,A05_preco,A05_quantidade_estoque,A05_tamanho,A05_peso_gramas,A05_ativo,A02_codigo,A03_codigo,A04_codigo,A05_custo)
 VALUES(P_sku,P_nome,P_descricao,P_preco,0,P_tamanho,P_peso_gramas,TRUE,P_categoria,P_material,P_pedra,P_custo);
END $$

CREATE PROCEDURE PROC_UPD_PRODUTO(IN P_codigo INT,IN P_sku VARCHAR(30),IN P_nome VARCHAR(100),IN P_descricao VARCHAR(255),IN P_preco DECIMAL(10,2),IN P_tamanho VARCHAR(20),IN P_peso_gramas DECIMAL(10,2),IN P_categoria INT,IN P_material INT,IN P_pedra INT,IN P_ativo BOOLEAN,IN P_custo DECIMAL(10,2))
BEGIN
 IF P_custo IS NOT NULL AND P_custo<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Custo deve ser maior que zero'; END IF;
 UPDATE PRODUTO_05 SET A05_sku=P_sku,A05_nome=P_nome,A05_descricao=P_descricao,A05_preco=P_preco,A05_tamanho=P_tamanho,A05_peso_gramas=P_peso_gramas,A02_codigo=P_categoria,A03_codigo=P_material,A04_codigo=P_pedra,A05_ativo=P_ativo,A05_custo=P_custo WHERE A05_codigo=P_codigo;
END $$

CREATE PROCEDURE PROC_SEL_PRODUTO()
BEGIN
 SELECT P.A05_codigo,P.A05_sku,P.A05_nome,P.A05_descricao,C.A02_nome categoria,M.A03_nome material,PE.A04_nome pedra,P.A05_preco,P.A05_custo,
 CASE WHEN P.A05_custo IS NOT NULL THEN ROUND((P.A05_preco-P.A05_custo)/P.A05_preco*100,1) END margem_percentual,
 P.A05_quantidade_estoque,P.A05_tamanho,P.A05_peso_gramas,P.A05_ativo
 FROM PRODUTO_05 P JOIN CATEGORIA_02 C ON P.A02_codigo=C.A02_codigo JOIN MATERIAL_03 M ON P.A03_codigo=M.A03_codigo LEFT JOIN PEDRA_04 PE ON P.A04_codigo=PE.A04_codigo ORDER BY P.A05_nome;
END $$

CREATE PROCEDURE PROC_INS_ITEM_VENDA(IN P_venda INT,IN P_produto INT,IN P_quantidade INT)
BEGIN
 DECLARE V_preco DECIMAL(10,2) DEFAULT NULL;
 DECLARE V_estoque INT DEFAULT NULL;
 DECLARE V_custo DECIMAL(10,2) DEFAULT NULL;
 DECLARE V_proximo_item INT;
 IF P_quantidade IS NULL OR P_quantidade<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantidade deve ser maior que zero'; END IF;
 SELECT A05_preco,A05_quantidade_estoque,A05_custo INTO V_preco,V_estoque,V_custo FROM PRODUTO_05 WHERE A05_codigo=P_produto AND A05_ativo=TRUE;
 IF V_estoque IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Produto inexistente ou inativo'; END IF;
 IF P_quantidade>V_estoque THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Estoque insuficiente'; END IF;
 SELECT COALESCE(MAX(A08_codigo),0)+1 INTO V_proximo_item FROM ITEM_VENDA_08 WHERE A07_codigo=P_venda;
 INSERT INTO ITEM_VENDA_08(A08_codigo,A07_codigo,A05_codigo,A08_quantidade,A08_valor_unitario,A08_valor_item,A08_custo_unitario)
 VALUES(V_proximo_item,P_venda,P_produto,P_quantidade,V_preco,V_preco*P_quantidade,V_custo);
END $$

CREATE PROCEDURE PROC_INS_COMPRA(IN P_fornecedor INT,IN P_produto INT,IN P_usuario INT,IN P_quantidade INT,IN P_data_pedido DATE,IN P_prazo DATE,IN P_observacao VARCHAR(255),IN P_valor_unitario DECIMAL(10,2),IN P_vencimento DATE)
BEGIN
 DECLARE V_compra INT;
 DECLARE V_produto_nome VARCHAR(100) DEFAULT NULL;
 IF P_quantidade IS NULL OR P_quantidade<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Quantidade deve ser maior que zero'; END IF;
 IF P_valor_unitario IS NULL OR P_valor_unitario<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Valor unitario deve ser maior que zero'; END IF;
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode registrar compras'; END IF;
 IF NOT EXISTS(SELECT 1 FROM FORNECEDOR_11 WHERE A11_codigo=P_fornecedor AND A11_ativo=TRUE)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Fornecedor inexistente ou inativo'; END IF;
 IF NOT EXISTS(SELECT 1 FROM PRODUTO_05 WHERE A05_codigo=P_produto AND A05_ativo=TRUE)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Produto inexistente ou inativo'; END IF;
 IF P_data_pedido IS NULL OR P_prazo IS NULL OR P_prazo<P_data_pedido
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Prazo de entrega anterior a data do pedido'; END IF;
 IF P_vencimento IS NULL OR P_vencimento<P_data_pedido
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Vencimento do pagamento anterior a data do pedido'; END IF;
 SELECT A05_nome INTO V_produto_nome FROM PRODUTO_05 WHERE A05_codigo=P_produto;
 INSERT INTO COMPRA_12(A12_data_pedido,A12_prazo_entrega,A12_quantidade,A12_valor_unitario,A12_observacao,A11_codigo,A05_codigo,A01_codigo)
 VALUES(P_data_pedido,P_prazo,P_quantidade,P_valor_unitario,P_observacao,P_fornecedor,P_produto,P_usuario);
 SET V_compra=LAST_INSERT_ID();
 INSERT INTO CONTA_PAGAR_13(A13_descricao,A13_valor,A13_vencimento,A12_codigo)
 VALUES(CONCAT('Compra #',V_compra,' - ',V_produto_nome),P_quantidade*P_valor_unitario,P_vencimento,V_compra);
END $$

CREATE PROCEDURE PROC_SEL_COMPRA(IN P_fornecedor INT)
BEGIN
 SELECT C.A12_codigo codigo,
 DATE_FORMAT(C.A12_data_pedido,'%d/%m/%Y') data_pedido_br,
 DATE_FORMAT(C.A12_prazo_entrega,'%d/%m/%Y') prazo_br,
 DATE_FORMAT(C.A12_data_entrega,'%d/%m/%Y') entrega_br,
 C.A12_quantidade quantidade,C.A12_status status,C.A12_observacao observacao,
 C.A12_valor_unitario valor_unitario,
 C.A12_valor_unitario*C.A12_quantidade valor_total,
 DATE_FORMAT(CP.A13_vencimento,'%d/%m/%Y') vencimento_br,
 CP.A13_status conta_status,
 F.A11_codigo fornecedor_codigo,F.A11_nome fornecedor,P.A05_nome produto,
 CASE WHEN C.A12_status='ENTREGUE' THEN DATEDIFF(C.A12_data_entrega,C.A12_prazo_entrega)
      WHEN C.A12_status='PENDENTE' THEN DATEDIFF(CURDATE(),C.A12_prazo_entrega) END dias
 FROM COMPRA_12 C JOIN FORNECEDOR_11 F ON F.A11_codigo=C.A11_codigo JOIN PRODUTO_05 P ON P.A05_codigo=C.A05_codigo
 LEFT JOIN CONTA_PAGAR_13 CP ON CP.A12_codigo=C.A12_codigo
 WHERE P_fornecedor IS NULL OR C.A11_codigo=P_fornecedor
 ORDER BY C.A12_data_pedido DESC,C.A12_codigo DESC;
END $$

CREATE PROCEDURE PROC_RECEBER_COMPRA(IN P_codigo INT,IN P_usuario INT,IN P_data_entrega DATE)
BEGIN
 DECLARE V_status VARCHAR(20) DEFAULT NULL;
 DECLARE V_pedido DATE;
 DECLARE V_produto INT;
 DECLARE V_fornecedor INT;
 DECLARE V_quantidade INT;
 DECLARE V_valor DECIMAL(10,2) DEFAULT NULL;
 SELECT A12_status,A12_data_pedido,A05_codigo,A11_codigo,A12_quantidade,A12_valor_unitario
 INTO V_status,V_pedido,V_produto,V_fornecedor,V_quantidade,V_valor
 FROM COMPRA_12 WHERE A12_codigo=P_codigo FOR UPDATE;
 IF V_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra nao encontrada'; END IF;
 IF V_status<>'PENDENTE' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra ja recebida ou cancelada'; END IF;
 IF P_data_entrega IS NULL OR P_data_entrega<V_pedido OR P_data_entrega>CURDATE()
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Data de entrega invalida: use entre a data do pedido e hoje'; END IF;
 CALL PROC_ENTRADA_ESTOQUE(V_produto,P_usuario,V_quantidade,CONCAT('Compra #',P_codigo),V_fornecedor);
 UPDATE COMPRA_12 SET A12_status='ENTREGUE',A12_data_entrega=P_data_entrega WHERE A12_codigo=P_codigo AND A12_status='PENDENTE';
 IF V_valor IS NOT NULL THEN UPDATE PRODUTO_05 SET A05_custo=V_valor WHERE A05_codigo=V_produto; END IF;
END $$

CREATE PROCEDURE PROC_CANCELAR_COMPRA(IN P_codigo INT,IN P_usuario INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode cancelar compras'; END IF;
 IF EXISTS(SELECT 1 FROM CONTA_PAGAR_13 WHERE A12_codigo=P_codigo AND A13_status='PAGA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra ja paga: nao pode ser cancelada'; END IF;
 UPDATE COMPRA_12 SET A12_status='CANCELADA' WHERE A12_codigo=P_codigo AND A12_status='PENDENTE';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Compra ja recebida ou cancelada'; END IF;
 UPDATE CONTA_PAGAR_13 SET A13_status='CANCELADA' WHERE A12_codigo=P_codigo AND A13_status='ABERTA';
END $$

CREATE PROCEDURE PROC_SEL_CONTA_PAGAR(IN P_somente_abertas BOOLEAN)
BEGIN
 SELECT CP.A13_codigo codigo,CP.A13_descricao descricao,CP.A13_valor valor,
 DATE_FORMAT(CP.A13_vencimento,'%d/%m/%Y') vencimento_br,
 DATE_FORMAT(CP.A13_data_pagamento,'%d/%m/%Y') pagamento_br,
 CP.A13_status status,F.A11_nome fornecedor,
 DATEDIFF(CURDATE(),CP.A13_vencimento) dias_atraso
 FROM CONTA_PAGAR_13 CP JOIN COMPRA_12 CO ON CO.A12_codigo=CP.A12_codigo JOIN FORNECEDOR_11 F ON F.A11_codigo=CO.A11_codigo
 WHERE NOT P_somente_abertas OR CP.A13_status='ABERTA'
 ORDER BY (CP.A13_status='ABERTA') DESC,
 CASE WHEN CP.A13_status='ABERTA' THEN CP.A13_vencimento END ASC,
 CP.A13_vencimento DESC;
END $$

CREATE PROCEDURE PROC_BAIXAR_CONTA_PAGAR(IN P_codigo INT,IN P_usuario INT,IN P_data_pagamento DATE)
BEGIN
 DECLARE V_status VARCHAR(10) DEFAULT NULL;
 DECLARE V_pedido DATE;
 IF NOT EXISTS(SELECT 1 FROM USUARIO_01 WHERE A01_codigo=P_usuario AND A01_ativo=TRUE AND A01_perfil='DONA')
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Somente a dona pode registrar pagamentos'; END IF;
 SELECT CP.A13_status,CO.A12_data_pedido INTO V_status,V_pedido
 FROM CONTA_PAGAR_13 CP JOIN COMPRA_12 CO ON CO.A12_codigo=CP.A12_codigo
 WHERE CP.A13_codigo=P_codigo FOR UPDATE;
 IF V_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Conta nao encontrada'; END IF;
 IF V_status<>'ABERTA' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Conta ja paga ou cancelada'; END IF;
 IF P_data_pagamento IS NULL OR P_data_pagamento<V_pedido OR P_data_pagamento>CURDATE()
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Data de pagamento invalida: use entre a data do pedido e hoje'; END IF;
 UPDATE CONTA_PAGAR_13 SET A13_status='PAGA',A13_data_pagamento=P_data_pagamento WHERE A13_codigo=P_codigo AND A13_status='ABERTA';
END $$
DELIMITER ;

-- Validacoes manuais:
-- CALL PROC_LOGIN_USUARIO('dona','123456'); (se senha nunca foi alterada)
-- SELECT A01_nome,A01_perfil,A01_ativo FROM USUARIO_01;
