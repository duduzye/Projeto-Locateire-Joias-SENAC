package br.com.joalheria.Pck_DAO;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;


@Component
public class ConexaoMySql {

    private final String url;
    private final String usuario;
    private final String senha;

    public ConexaoMySql(
            @Value("${spring.datasource.url}") String url,
            @Value("${spring.datasource.username}") String usuario,
            @Value("${spring.datasource.password:}") String senha) {

        this.url = url;
        this.usuario = usuario;
        this.senha = senha;
    }

    public Connection abrir() throws SQLException {
        return DriverManager.getConnection(url, usuario, senha);
    }

    public void fechar(Connection conexao) {
        if (conexao != null) {
            try {
                conexao.close();
            } catch (SQLException e) {
                System.err.println("Falha ao fechar a conexão: " + e.getMessage());
            }
        }
    }

    public void fechar(Connection conexao, Statement comando, ResultSet resultado) {
        if (resultado != null) {
            try {
                resultado.close();
            } catch (SQLException e) {
                System.err.println("Falha ao fechar o ResultSet: " + e.getMessage());
            }
        }
        if (comando != null) {
            try {
                comando.close();
            } catch (SQLException e) {
                System.err.println("Falha ao fechar o Statement: " + e.getMessage());
            }
        }
        fechar(conexao);
    }

    public boolean testar() {
        try (Connection conexao = abrir()) {
            return conexao.isValid(2);
        } catch (SQLException e) {
            return false;
        }
    }
}