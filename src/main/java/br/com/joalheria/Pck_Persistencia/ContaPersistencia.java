package br.com.joalheria.Pck_Persistencia;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.math.BigDecimal;
import java.sql.Date;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Repository
public class ContaPersistencia {

    private final JdbcTemplate jdbc;

    public ContaPersistencia(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // CONSULTAS

    // somenteAbertas=true lista só o que ainda falta pagar.
    public List<Map<String, Object>> contasPagar(boolean somenteAbertas) {
        return jdbc.queryForList("CALL PROC_SEL_CONTA_PAGAR(?)", somenteAbertas);
    }

    // Totais para os cartões e alertas (financeiro e dashboard).
    public Map<String, Object> resumo() {
        return jdbc.queryForMap("""
            SELECT
                COALESCE(SUM(CASE WHEN A13_status = 'ABERTA'
                    AND A13_vencimento BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 29 DAY)
                    THEN A13_valor END), 0) AS a_pagar_30,
                COALESCE(SUM(CASE WHEN A13_status = 'ABERTA'
                    AND A13_vencimento BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 7 DAY)
                    THEN A13_valor END), 0) AS vence_7_valor,
                COUNT(CASE WHEN A13_status = 'ABERTA'
                    AND A13_vencimento BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 7 DAY)
                    THEN 1 END) AS vence_7_qtd,
                COALESCE(SUM(CASE WHEN A13_status = 'ABERTA'
                    AND A13_vencimento < CURDATE()
                    THEN A13_valor END), 0) AS atrasado_valor,
                COUNT(CASE WHEN A13_status = 'ABERTA'
                    AND A13_vencimento < CURDATE()
                    THEN 1 END) AS atrasado_qtd,
                COALESCE(SUM(CASE WHEN A13_status = 'PAGA'
                    AND A13_data_pagamento >= DATE_FORMAT(CURDATE(), '%Y-%m-01')
                    THEN A13_valor END), 0) AS pago_mes
            FROM CONTA_PAGAR_13
            """);
    }

    // Quanto sai em cada uma das próximas 5 semanas (30 dias), com acumulado.
    public List<Map<String, Object>> fluxoSemanal() {
        Map<Integer, Map<String, Object>> porSemana = new HashMap<>();

        List<Map<String, Object>> linhas = jdbc.queryForList("""
            SELECT DATEDIFF(A13_vencimento, CURDATE()) DIV 7 AS semana,
                   SUM(A13_valor) AS total,
                   COUNT(*) AS qtd
            FROM CONTA_PAGAR_13
            WHERE A13_status = 'ABERTA'
              AND A13_vencimento BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 29 DAY)
            GROUP BY semana
            """);

        for (Map<String, Object> r : linhas) {
            porSemana.put(((Number) r.get("semana")).intValue(), r);
        }

        LocalDate hoje = LocalDate.now();
        DateTimeFormatter dia = DateTimeFormatter.ofPattern("dd/MM");
        BigDecimal acumulado = BigDecimal.ZERO;
        List<Map<String, Object>> semanas = new ArrayList<>();

        for (int i = 0; i < 5; i++) {
            LocalDate inicio = hoje.plusDays(7L * i);
            LocalDate fim = inicio.plusDays(6);
            if (fim.isAfter(hoje.plusDays(29))) {
                fim = hoje.plusDays(29);
            }

            Map<String, Object> r = porSemana.get(i);
            BigDecimal total = r == null
                    ? BigDecimal.ZERO
                    : new BigDecimal(String.valueOf(r.get("total")));
            long qtd = r == null ? 0L : ((Number) r.get("qtd")).longValue();
            acumulado = acumulado.add(total);

            Map<String, Object> linha = new LinkedHashMap<>();
            linha.put("periodo", dia.format(inicio) + " a " + dia.format(fim));
            linha.put("qtd", qtd);
            linha.put("total", total);
            linha.put("acumulado", acumulado);
            semanas.add(linha);
        }

        return semanas;
    }

    // ALTERACOES

    public void pagar(int id, int usuario, LocalDate dataPagamento) {
        jdbc.update(
                "CALL PROC_BAIXAR_CONTA_PAGAR(?,?,?)",
                id,
                usuario,
                Date.valueOf(dataPagamento)
        );
    }
}