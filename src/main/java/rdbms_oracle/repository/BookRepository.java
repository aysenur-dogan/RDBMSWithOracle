package rdbms_oracle.repository;

import org.springframework.stereotype.Repository;
import rdbms_oracle.dto.BookDto;
import oracle.jdbc.OracleTypes;
import javax.sql.DataSource;
import java.sql.*;
import java.util.ArrayList;
import java.util.List;

@Repository
public class BookRepository {

    private final DataSource dataSource;

    public BookRepository(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    public void importBooks(String rawData) throws SQLException {
        try (Connection connection = dataSource.getConnection()) {

            CallableStatement xmlFunction = connection.prepareCall("{ ? = call BOOK_OPERATIONS.RAW_TO_XML(?) }");
            xmlFunction.registerOutParameter(1, Types.CLOB);
            xmlFunction.setString(2, rawData);
            xmlFunction.execute();
            Clob xmlClob = xmlFunction.getClob(1);

            CallableStatement jsonFunction = connection.prepareCall("{ ? = call BOOK_OPERATIONS.RAW_TO_JSON(?) }");
            jsonFunction.registerOutParameter(1, Types.CLOB);
            jsonFunction.setString(2, rawData);
            jsonFunction.execute();
            Clob jsonClob = jsonFunction.getClob(1);

            CallableStatement importProcedure = connection.prepareCall("{ call BOOK_OPERATIONS.IMPORT_BOOKS(?, ?) }");
            importProcedure.setClob(1, xmlClob);
            importProcedure.setClob(2, jsonClob);
            importProcedure.execute();
        }
    }

    public List<BookDto> getBooks() throws SQLException {
        List<BookDto> books = new ArrayList<>();

        try (Connection connection = dataSource.getConnection()) {
            CallableStatement statement = connection.prepareCall("{ call BOOK_OPERATIONS.GET_BOOKS(?) }");
            statement.registerOutParameter(1, OracleTypes.CURSOR);            statement.execute();

            ResultSet resultSet = (ResultSet) statement.getObject(1);

            while (resultSet.next()) {
                books.add(new BookDto(
                        resultSet.getLong("id"),
                        resultSet.getString("title"),
                        resultSet.getString("author_name"),
                        resultSet.getString("publisher_name")
                ));
            }
        }

        return books;
    }
}