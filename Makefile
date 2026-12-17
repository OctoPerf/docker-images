TAG ?= latest

# Maven resolves no Playwright version named "latest": fail before building anything.
ifneq ($(filter playwright.%,$(MAKECMDGOALS)),)
ifeq ($(TAG),latest)
$(error playwright needs its version: make $(MAKECMDGOALS) TAG=<version>, e.g. TAG=1.64.0)
endif
endif

# Images built on the JDK: one build per JDK line, tagged with it.
#   java, java-ssh, jmeter: octoperf/<image>:jdk21, :jdk25
#   playwright:             octoperf/playwright:<TAG>-jdk21, :<TAG>-jdk25  (TAG = the Playwright version)
# The line in LATEST_JDK is also tagged :latest (and :<TAG> when TAG is set).
JDKS ?= 21 25
LATEST_JDK ?= 25
JDK_IMAGES := java java-ssh jmeter playwright

# jdk21 is the image of before #4417 (Ubuntu 24.04, JMeter's own Groovy); jdk25 is on 26.04 with Groovy 3.0.25.
ubuntu_for = $(if $(filter 21,$(1)),24.04,26.04)
jdk_tag = $(if $(filter playwright,$(1)),$(TAG)-jdk$(2),jdk$(2))
aliases = latest $(filter-out latest,$(TAG))

# Only java pulls its base (ubuntu): the others build FROM the jdk<N> tag of their parent
# (java <- java-ssh <- jmeter, java <- playwright) and never rebuild it. Jenkins chains the jobs,
# so the parent's job has just built it on the same Docker daemon; Docker pulls it from Docker Hub
# when it is not there. To build a parent and its children by hand, name them in order:
#   make java.docker.build java-ssh.docker.build jmeter.docker.build
$(JDK_IMAGES:%=%.docker.build): %.docker.build:
	$(foreach jdk,$(JDKS),docker build --build-arg JAVA_VERSION=$(jdk) --build-arg TAG=$(TAG) --no-cache $(if $(filter java,$*),--pull --build-arg UBUNTU_VERSION=$(call ubuntu_for,$(jdk))) -t octoperf/$*:$(call jdk_tag,$*,$(jdk)) $*/ &&) true
	$(foreach alias,$(aliases),docker tag octoperf/$*:$(call jdk_tag,$*,$(LATEST_JDK)) octoperf/$*:$(alias) &&) true

$(JDK_IMAGES:%=%.docker.push): %.docker.push: %.docker.build
	$(foreach jdk,$(JDKS),docker push octoperf/$*:$(call jdk_tag,$*,$(jdk)) &&) true
	$(foreach alias,$(aliases),docker push octoperf/$*:$(alias) &&) true

%.docker.build:
	docker build --build-arg TAG=${TAG} --no-cache --pull -t octoperf/$*:latest -t octoperf/$*:$(TAG) $*/

%.docker.push: %.docker.build
	docker push octoperf/$*:latest 
	docker push octoperf/$*:$(TAG)
