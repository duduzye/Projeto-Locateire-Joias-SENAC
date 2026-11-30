package br.com.joalheria.Pck_Persistencia;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

import java.sql.Timestamp;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

@Repository
public class RelatorioPersistencia {

    private final JdbcTemplate jdbc;

    public RelatorioPersistencia(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // DASHBOARD

    public Map<String, Object> dashboard(
            LocalDate inicio, LocalDate fim) {

        return jdbc.queryForMap(
                "CALL PROC_DASHBOARD(?,?)",
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.atTime(23, 59, 59))
        );
    }

    public List<Map<String, Object>> dashboardDetalhado(
            LocalDate inicio, LocalDate fim) {

        return jdbc.queryForList(
                "CALL PROC_DASHBOARD_DETALHADO(?,?)",
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.atTime(23, 59, 59))
        );
    }

    // RANKING DOS 10 PRODUTOS MAIS VENDIDOS

    public List<Map<String, Object>> produtosMaisVendidos(
            LocalDate inicio, LocalDate fim) {

        String sql = """
            SELECT
                p.A05_codigo AS codigo,
                p.A05_nome AS produto,
                p.A05_sku AS sku,
                SUM(i.A08_quantidade) AS quantidade_vendida,
                SUM(i.A08_valor_item) AS faturamento_total
            FROM ITEM_VENDA_08 i
            INNER JOIN PRODUTO_05 p
                ON i.A05_codigo = p.A05_codigo
            INNER JOIN VENDA_07 v
                ON i.A07_codigo = v.A07_codigo
            WHERE v.A07_data >= ?
              AND v.A07_data < ?
            GROUP BY
                p.A05_codigo,
                p.A05_nome,
                p.A05_sku
            ORDER BY
                quantidade_vendida DESC,
                p.A05_nome ASC
            LIMIT 10
            """;

        return jdbc.queryForList(
                sql,
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.plusDays(1).atStartOfDay())
        );
    }

    // CUSTO E MARGEM DE LUCRO
    // Só entram no lucro os itens vendidos com custo conhecido; o faturamento
    // dos itens sem custo aparece à parte (faturamento_sem_custo).

    public Map<String, Object> margemGeral(
            LocalDate inicio, LocalDate fim) {

        String sql = """
            SELECT
                t.faturamento_total,
                t.faturamento_sem_custo,
                t.custo_total,
                (t.faturamento_com_custo - t.custo_total) AS lucro_bruto,
                CASE
                    WHEN t.faturamento_com_custo > 0
                        THEN ROUND(
                            (t.faturamento_com_custo - t.custo_total)
                            / t.faturamento_com_custo * 100, 1)
                END AS margem_percentual
            FROM (
                SELECT
                    COALESCE(SUM(i.A08_valor_item), 0)
                        AS faturamento_total,
                    COALESCE(SUM(CASE WHEN i.A08_custo_unitario IS NULL
                        THEN i.A08_valor_item END), 0)
                        AS faturamento_sem_custo,
                    COALESCE(SUM(CASE WHEN i.A08_custo_unitario IS NOT NULL
                        THEN i.A08_valor_item END), 0)
                        AS faturamento_com_custo,
                    COALESCE(SUM(CASE WHEN i.A08_custo_unitario IS NOT NULL
                        THEN i.A08_quantidade * i.A08_custo_unitario END), 0)
                        AS custo_total
                FROM ITEM_VENDA_08 i
                INNER JOIN VENDA_07 v
                    ON i.A07_codigo = v.A07_codigo
                WHERE v.A07_data >= ?
                  AND v.A07_data < ?
            ) t
            """;

        return jdbc.queryForMap(
                sql,
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.plusDays(1).atStartOfDay())
        );
    }

    // RANKING DOS 10 PRODUTOS MAIS LUCRATIVOS

    public List<Map<String, Object>> maisLucrativos(
            LocalDate inicio, LocalDate fim) {

        String sql = """
            SELECT
                p.A05_codigo AS codigo,
                p.A05_nome AS produto,
                p.A05_sku AS sku,
                SUM(i.A08_quantidade) AS quantidade_vendida,
                SUM(i.A08_valor_item) AS faturamento,
                SUM(i.A08_quantidade * i.A08_custo_unitario) AS custo,
                SUM(i.A08_valor_item
                    - i.A08_quantidade * i.A08_custo_unitario) AS lucro,
                ROUND(SUM(i.A08_valor_item
                    - i.A08_quantidade * i.A08_custo_unitario)
                    / SUM(i.A08_valor_item) * 100, 1) AS margem_percentual
            FROM ITEM_VENDA_08 i
            INNER JOIN PRODUTO_05 p
                ON i.A05_codigo = p.A05_codigo
            INNER JOIN VENDA_07 v
                ON i.A07_codigo = v.A07_codigo
            WHERE v.A07_data >= ?
              AND v.A07_data < ?
              AND i.A08_custo_unitario IS NOT NULL
            GROUP BY
                p.A05_codigo,
                p.A05_nome,
                p.A05_sku
            ORDER BY
                lucro DESC,
                p.A05_nome ASC
            LIMIT 10
            """;

        return jdbc.queryForList(
                sql,
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.plusDays(1).atStartOfDay())
        );
    }

    // LUCRO E MARGEM POR CATEGORIA

    public List<Map<String, Object>> lucroPorCategoria(
            LocalDate inicio, LocalDate fim) {

        String sql = """
            SELECT
                c.A02_nome AS categoria,
                SUM(i.A08_quantidade) AS quantidade_vendida,
                SUM(i.A08_valor_item) AS faturamento,
                SUM(i.A08_quantidade * i.A08_custo_unitario) AS custo,
                SUM(i.A08_valor_item
                    - i.A08_quantidade * i.A08_custo_unitario) AS lucro,
                ROUND(SUM(i.A08_valor_item
                    - i.A08_quantidade * i.A08_custo_unitario)
                    / SUM(i.A08_valor_item) * 100, 1) AS margem_percentual
            FROM ITEM_VENDA_08 i
            INNER JOIN PRODUTO_05 p
                ON i.A05_codigo = p.A05_codigo
            INNER JOIN CATEGORIA_02 c
                ON p.A02_codigo = c.A02_codigo
            INNER JOIN VENDA_07 v
                ON i.A07_codigo = v.A07_codigo
            WHERE v.A07_data >= ?
              AND v.A07_data < ?
              AND i.A08_custo_unitario IS NOT NULL
            GROUP BY
                c.A02_codigo,
                c.A02_nome
            ORDER BY
                lucro DESC,
                c.A02_nome ASC
            """;

        return jdbc.queryForList(
                sql,
                Timestamp.valueOf(inicio.atStartOfDay()),
                Timestamp.valueOf(fim.plusDays(1).atStartOfDay())
        );
    }
}