package rdbms_oracle.service;

import org.springframework.stereotype.Service;
import rdbms_oracle.dto.BookDto;
import rdbms_oracle.repository.BookRepository;

import java.sql.SQLException;
import java.util.List;

@Service
public class BookService {

    private final BookRepository bookRepository;

    public BookService(BookRepository bookRepository) {
        this.bookRepository = bookRepository;
    }

    public void importBooks(String rawData) throws SQLException {
        bookRepository.importBooks(rawData);
    }

    public List<BookDto> getBooks() throws SQLException {
        return bookRepository.getBooks();
    }
}