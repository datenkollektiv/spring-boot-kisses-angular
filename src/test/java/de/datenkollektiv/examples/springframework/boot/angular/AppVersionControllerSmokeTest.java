package de.datenkollektiv.examples.springframework.boot.angular;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureRestTestClient;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.client.RestTestClient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.boot.test.context.SpringBootTest.WebEnvironment.RANDOM_PORT;

@SpringBootTest(classes = AngularApplication.class, webEnvironment = RANDOM_PORT)
@AutoConfigureRestTestClient
class AppVersionControllerSmokeTest {

    @Autowired
    protected RestTestClient restTestClient;

    @Test
    void shouldServeAppVersion() {
        AppVersion version = this.restTestClient.get().uri("/server/version")
                .exchange()
                .expectStatus().isOk()
                .expectBody(AppVersion.class)
                .returnResult()
                .getResponseBody();

        assertThat(version).isNotNull();
        assertThat(version.number())
                .as("version must be served from build metadata, not the legacy placeholder")
                .isNotBlank()
                .isNotEqualTo("42");
        assertThat(version.buildDate()).isNotBlank();
    }
}
