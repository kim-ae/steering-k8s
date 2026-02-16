package br.com.kimae.docker_demo;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.beans.factory.annotation.Value;


@RestController
public class HomeController {

    @Value("${my.property:null}")
    private String myProperty;

    @Value("${spring.application.name}")
    private String name;

    @GetMapping("/")
    public String home() {
        return "I'm "+ name +"\n Welcome to the Docker Demo! my.property: " + myProperty + "\n";
    }
}