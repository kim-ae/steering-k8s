package com.kimae.javaspringbootwebapp.home;

import org.apache.logging.log4j.util.Strings;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.lang.Nullable;
import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.servlet.ModelAndView;

@Controller
public class HomeController {
	private static final String DEFAULT_MESSAGE = "This is a default message";
	@Value("${app.envprop}")
	private String envprop;
	@Value("${app.id}")
	private String id;

	@GetMapping
	public ModelAndView index(@RequestParam("message") @Nullable String message){
		var viewMessage = Strings.isBlank(message) ? DEFAULT_MESSAGE : message;
		var view = new ModelAndView("index");
		view.addObject("message", viewMessage);
		view.addObject("envprop", envprop);
		view.addObject("id", id);
		return view;
	}
}
