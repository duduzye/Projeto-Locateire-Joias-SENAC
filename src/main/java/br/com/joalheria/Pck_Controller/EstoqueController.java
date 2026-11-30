package br.com.joalheria.Pck_Controller;

import br.com.joalheria.Pck_Model.CompraForm;
import br.com.joalheria.Pck_Model.EstoqueForm;
import br.com.joalheria.Pck_Persistencia.ProdutoPersistencia;
import br.com.joalheria.Pck_Persistencia.EstoquePersistencia;
import br.com.joalheria.Pck_Persistencia.FornecedorPersistencia;
import br.com.joalheria.Pck_Persistencia.UsuarioPersistencia;
import br.com.joalheria.Pck_Service.Mensagens;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.time.LocalDate;

@Controller
@RequestMapping("/estoque")
public class EstoqueController {
    private final ProdutoPersistencia produtos;
    private final FornecedorPersistencia fornecedores;
    private final EstoquePersistencia estoque;
    private final UsuarioPersistencia usuarios;
    public EstoqueController(ProdutoPersistencia produtos, FornecedorPersistencia fornecedores,
                             EstoquePersistencia estoque, UsuarioPersistencia usuarios){
        this.produtos=produtos;
        this.fornecedores=fornecedores;
        this.estoque=estoque;
        this.usuarios=usuarios;
    }

    // ---------- TELA: duas abas (movimentacoes | compras) ----------

    @GetMapping public String listar(@RequestParam(defaultValue="movimentacoes") String aba,
                                     @RequestParam(required=false) Integer fornecedor,Model model){
        String abaAtual="compras".equals(aba)?"compras":"movimentacoes";
        montarPagina(model,abaAtual,fornecedor);
        if("compras".equals(abaAtual)){
            CompraForm f=new CompraForm();f.fornecedor=fornecedor;
            model.addAttribute("compraForm",f);
        }
        return "estoque";
    }
    // Dados da tela. Os selects de produto e fornecedor servem aos dois formulários.
    private void montarPagina(Model model,String aba,Integer filtro){
        model.addAttribute("aba",aba);
        model.addAttribute("produtos",produtos.produtosAtivos());
        model.addAttribute("fornecedores",fornecedores.fornecedoresAtivos());
        if("compras".equals(aba)){
            model.addAttribute("compras",estoque.compras(filtro));
            model.addAttribute("fornecedoresFiltro",fornecedores.fornecedores());
            model.addAttribute("filtro",filtro);
            model.addAttribute("hoje",LocalDate.now());
        }else{
            model.addAttribute("movimentos",estoque.movimentacoes());
        }
    }

    // ---------- MOVIMENTACOES (entrada avulsa e saida) ----------

    @PostMapping("/movimentar") public String movimentar(@Valid @ModelAttribute EstoqueForm estoqueForm,BindingResult valid,
                                                         Authentication authentication, RedirectAttributes flash){
        if(valid.hasErrors()){flash.addFlashAttribute("erro",mensagem(valid));return "redirect:/estoque";}
        try{
            int usuario=usuarios.donaId(authentication.getName());
            if("ENTRADA".equals(estoqueForm.tipo))estoque.entradaEstoque(estoqueForm.produto,usuario,estoqueForm.quantidade,estoqueForm.observacao,estoqueForm.fornecedor);
            else if("SAIDA".equals(estoqueForm.tipo))estoque.saidaEstoque(estoqueForm.produto,usuario,estoqueForm.quantidade,estoqueForm.observacao);
            else throw new IllegalArgumentException("Tipo de movimentação inválido.");
            flash.addFlashAttribute("sucesso","Estoque atualizado!");
        }catch(Exception e){flash.addFlashAttribute("erro",Mensagens.erro(e));}
        return "redirect:/estoque";
    }

    // ---------- COMPRAS AOS FORNECEDORES ----------

    @PostMapping("/compras/salvar") public String salvarCompra(@Valid @ModelAttribute CompraForm compraForm,BindingResult valid,
                                                               Authentication auth,Model model,RedirectAttributes flash){
        if(!valid.hasErrors()){
            try{
                estoque.inserirCompra(compraForm,usuarios.donaId(auth.getName()));
                flash.addFlashAttribute("sucesso","Compra registrada!");
                flash.addAttribute("aba","compras");
                flash.addAttribute("fornecedor",compraForm.fornecedor);
                return "redirect:/estoque";
            }catch(Exception e){model.addAttribute("erro",Mensagens.erro(e));}
        }
        // Erro: reabre a aba de compras com o formulário preenchido.
        montarPagina(model,"compras",null);
        return "estoque";
    }
    @PostMapping("/compras/{id}/receber") public String receberCompra(@PathVariable int id,
                                                                      @RequestParam @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) LocalDate dataEntrega,
                                                                      @RequestParam(required=false) Integer filtro,Authentication auth,RedirectAttributes flash){
        try{
            estoque.receberCompra(id,usuarios.donaId(auth.getName()),dataEntrega);
            flash.addFlashAttribute("sucesso","Entrega registrada e estoque atualizado!");
        }catch(Exception e){flash.addFlashAttribute("erro",Mensagens.erro(e));}
        return voltarCompras(filtro,flash);
    }
    @PostMapping("/compras/{id}/cancelar") public String cancelarCompra(@PathVariable int id,
                                                                        @RequestParam(required=false) Integer filtro,Authentication auth,RedirectAttributes flash){
        try{
            estoque.cancelarCompra(id,usuarios.donaId(auth.getName()));
            flash.addFlashAttribute("sucesso","Compra cancelada.");
        }catch(Exception e){flash.addFlashAttribute("erro",Mensagens.erro(e));}
        return voltarCompras(filtro,flash);
    }
    // Volta para a aba de compras mantendo o filtro de fornecedor.
    private String voltarCompras(Integer filtro,RedirectAttributes flash){
        flash.addAttribute("aba","compras");
        if(filtro!=null)flash.addAttribute("fornecedor",filtro);
        return "redirect:/estoque";
    }

    // Valor não numérico vira mensagem amigável; nos demais casos usa o texto da validação.
    private String mensagem(BindingResult valid){
        boolean conversao=valid.getAllErrors().stream().anyMatch(e->e instanceof FieldError f&&f.isBindingFailure());
        return conversao?"Confira os dados da movimentação.":valid.getAllErrors().get(0).getDefaultMessage();
    }
}