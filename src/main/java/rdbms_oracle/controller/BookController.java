package rdbms_oracle.controller;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import rdbms_oracle.dto.BookDto;
import rdbms_oracle.service.BookService;

import java.sql.SQLException;
import java.util.List;

@RestController
@RequestMapping("/api/books")
public class BookController {

    private final BookService bookService;

    public BookController(BookService bookService) {
        this.bookService = bookService;
    }

    @PostMapping("/import")
    public ResponseEntity<String> importBooks(@RequestBody String rawData) {
        try {
            bookService.importBooks(rawData);
            return ResponseEntity.ok("Books imported successfully.");
        } catch (SQLException e) {
            if (e.getMessage() != null && e.getMessage().contains("ORA-200")) {
                return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                        .body("Invalid input data: " + e.getMessage());
            }
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body("Database error: " + e.getMessage());
        }
    }

    @GetMapping
    public ResponseEntity<?> getBooks() {
        try {
            List<BookDto> books = bookService.getBooks();
            return ResponseEntity.ok(books);
        } catch (SQLException e) {
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body("Database error: " + e.getMessage());
        }
    }
}