package com.example.demo;

import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertEquals;

class HelloWorldApplicationTest {

    @Test
    void shouldReturnHelloWorldGreeting() {
        assertEquals("Hello World from Java & Jenkins!", HelloWorldApplication.getGreeting());
    }
}
