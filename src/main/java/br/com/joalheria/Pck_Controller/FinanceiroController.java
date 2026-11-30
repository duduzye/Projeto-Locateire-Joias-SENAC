package br.com.joalheria.Pck_Controller;

import br.com.joalheria.Pck_Persistencia.ContaPersistencia;
import br.com.joalheria.Pck_Persistencia.UsuarioPersistencia;
import br.com.joalheria.Pck_Service.Mensagens;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.time.LocalDate;

@Controller
@RequestMapping("/financeiro")
public class FinanceiroController {
    private final ContaPersistencia contas;
    private final UsuarioPersistencia usuarios;
    public FinanceiroController(ContaPersistencia contas, UsuarioPersistencia usuarios){
        this.contas=contas;
        this.usuarios=usuarios;
    }

    // todas=true mostra também as contas pagas e canceladas.
    @GetMapping public String listar(@RequestParam(defaultValue="false") boolean todas,Model model){
        model.addAttribute("resumo",contas.resumo());
        model.addAttribute("semanas",contas.fluxoSemanal());
        model.addAttribute("contas",contas.contasPagar(!todas));
        model.addAttribute("todas",todas);
        model.addAttribute("hoje",LocalDate.now());
        return "financeiro";
    }

    @PostMapping("/{id}/pagar") public String pagar(@PathVariable int id,
                                                    @RequestParam @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate dataPagamento,
                                                    @RequestParam(defaultValue="false") boolean todas,Authentication auth,RedirectAttributes flash){
        try{
            contas.pagar(id,usuarios.donaId(auth.getName()),dataPagamento);
            flash.addFlashAttribute("sucesso","Pagamento registrado!");
        }catch(Exception e){flash.addFlashAttribute("erro",Mensagens.erro(e));}
        if(todas)flash.addAttribute("todas",true);
        return "redirect:/financeiro";
    }
}