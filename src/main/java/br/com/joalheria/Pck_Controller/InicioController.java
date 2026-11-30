package br.com.joalheria.Pck_Controller;

import br.com.joalheria.Pck_Persistencia.ContaPersistencia;
import br.com.joalheria.Pck_Persistencia.EstoquePersistencia;
import br.com.joalheria.Pck_Persistencia.RelatorioPersistencia;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;

@Controller
public class InicioController {

    private final RelatorioPersistencia relatorio;
    private final EstoquePersistencia estoque;
    private final ContaPersistencia contas;

    public InicioController(RelatorioPersistencia relatorio,
                            EstoquePersistencia estoque,
                            ContaPersistencia contas) {
        this.relatorio = relatorio;
        this.estoque = estoque;
        this.contas = contas;
    }

    @GetMapping("/")
    public String inicio() {
        return "redirect:/dashboard";
    }

    @GetMapping("/login")
    public String login() {
        return "login";
    }

    @GetMapping("/dashboard")
    public String dashboard(
            @RequestParam(required = false) String inicio,
            @RequestParam(required = false) String fim,
            Model model) {

        LocalDate dataInicio = (inicio == null || inicio.isBlank())
                ? LocalDate.now().withDayOfMonth(1)
                : LocalDate.parse(inicio);

        LocalDate dataFim = (fim == null || fim.isBlank())
                ? LocalDate.now()
                : LocalDate.parse(fim);

        if (dataInicio.isAfter(dataFim)) {
            dataInicio = dataFim;
        }

        // FILTROS DE DATA
        model.addAttribute("inicio", dataInicio);
        model.addAttribute("fim", dataFim);

        // INDICADORES GERAIS
        model.addAttribute("indicadores",
                relatorio.dashboard(dataInicio, dataFim));

        // VENDAS DO PERÍODO
        model.addAttribute("vendas",
                relatorio.dashboardDetalhado(dataInicio, dataFim));

        // RANKING DOS PRODUTOS MAIS VENDIDOS
        model.addAttribute("maisVendidos",
                relatorio.produtosMaisVendidos(dataInicio, dataFim));

        // CUSTO E MARGEM DE LUCRO
        model.addAttribute("margem",
                relatorio.margemGeral(dataInicio, dataFim));

        // RANKING DOS PRODUTOS MAIS LUCRATIVOS
        model.addAttribute("maisLucrativos",
                relatorio.maisLucrativos(dataInicio, dataFim));

        // LUCRO E MARGEM POR CATEGORIA
        model.addAttribute("lucroCategorias",
                relatorio.lucroPorCategoria(dataInicio, dataFim));

        // CONTAS A PAGAR: ALERTAS DE ATRASO E VENCIMENTO
        model.addAttribute("contasResumo", contas.resumo());

        // NOVA FUNCIONALIDADE DO PI:
        // ANÁLISE INTELIGENTE DE ESTOQUE
        model.addAttribute("analiseEstoque",
                estoque.analiseEstoque(dataInicio, dataFim));

        return "dashboard";
    }
}