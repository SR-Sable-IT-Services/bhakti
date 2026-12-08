package com.sablesit.bhakti;

import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.forwardedUrl;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(properties = "spring.datasource.url=jdbc:h2:mem:home;MODE=PostgreSQL;DB_CLOSE_DELAY=-1")
@AutoConfigureMockMvc
class HomeControllerTest {
    @Autowired MockMvc mvc;

    @Test
    void theBareAddressLeadsToTheAdminUi() throws Exception {
        mvc.perform(get("/")).andExpect(status().isFound()).andExpect(header().string("Location", "/admin/"));
    }

    @Test
    void theRedirectStaysRelativeBehindAProxy() throws Exception {
        mvc.perform(get("/").header("X-Forwarded-Host", "products.quantum-stack.com").header("X-Forwarded-Proto", "https"))
                .andExpect(header().string("Location", "/admin/"));
    }

    @Test
    void theAdminAddressesServeThePage() throws Exception {
        mvc.perform(get("/admin")).andExpect(forwardedUrl("/admin/index.html"));
        mvc.perform(get("/admin/")).andExpect(forwardedUrl("/admin/index.html"));
        String html = mvc.perform(get("/admin/index.html")).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        assertTrue(html.contains("<div id=\"root\">"), "the React page is served");
    }

    @Test
    void robotsKeepsCrawlersOutOfTheAdminAndApi() throws Exception {
        mvc.perform(get("/robots.txt")).andExpect(status().isOk())
                .andExpect(content().string(org.hamcrest.Matchers.containsString("Disallow: /admin")));
    }
}
