package br.com.joalheria.Pck_Model;

import jakarta.validation.constraints.*;
import org.springframework.format.annotation.DateTimeFormat;

import java.math.BigDecimal;
import java.time.LocalDate;

public class CompraForm {
    @NotNull(message="Selecione o fornecedor.") public Integer fornecedor;
    @NotNull(message="Selecione o produto.") public Integer produto;
    @NotNull(message="Informe a quantidade.")
    @Min(value=1, message="A quantidade deve ser maior que zero.") public Integer quantidade;
    @NotNull(message="Informe o valor unitário.")
    @DecimalMin(value="0.01", message="O valor unitário deve ser maior que zero.")
    @Digits(integer=8, fraction=2, message="Use no máximo 2 casas decimais.") public BigDecimal valorUnitario;
    @NotNull(message="Informe a data do pedido.")
    @PastOrPresent(message="A data do pedido não pode ser futura.")
    @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) public LocalDate dataPedido = LocalDate.now();
    @NotNull(message="Informe o prazo de entrega.")
    @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) public LocalDate prazoEntrega;
    @NotNull(message="Informe o vencimento do pagamento.")
    @DateTimeFormat(iso=DateTimeFormat.ISO.DATE) public LocalDate vencimento;
    @Size(max=255, message="A observação pode ter no máximo 255 caracteres.") public String observacao;

    @AssertTrue(message="O prazo de entrega não pode ser anterior à data do pedido.")
    public boolean isPrazoValido(){
        return dataPedido==null || prazoEntrega==null || !prazoEntrega.isBefore(dataPedido);
    }

    @AssertTrue(message="O vencimento do pagamento não pode ser anterior à data do pedido.")
    public boolean isVencimentoValido(){
        return dataPedido==null || vencimento==null || !vencimento.isBefore(dataPedido);
    }

    public Integer getFornecedor(){return fornecedor;}
    public void setFornecedor(Integer v){fornecedor=v;}
    public Integer getProduto(){return produto;}
    public void setProduto(Integer v){produto=v;}
    public Integer getQuantidade(){return quantidade;}
    public void setQuantidade(Integer v){quantidade=v;}
    public BigDecimal getValorUnitario(){return valorUnitario;}
    public void setValorUnitario(BigDecimal v){valorUnitario=v;}
    public LocalDate getDataPedido(){return dataPedido;}
    public void setDataPedido(LocalDate v){dataPedido=v;}
    public LocalDate getPrazoEntrega(){return prazoEntrega;}
    public void setPrazoEntrega(LocalDate v){prazoEntrega=v;}
    public LocalDate getVencimento(){return vencimento;}
    public void setVencimento(LocalDate v){vencimento=v;}
    public String getObservacao(){return observacao;}
    public void setObservacao(String v){observacao=v;}
}