lib:
	@goose -O2 --standalone --header pybind.h -o pybind.c pybind.goose
	@gcc -O3 -shared -fPIC -o libnqueens.so pybind.c get_addr.c
	@rm pybind.c pybind.h
	@python3 ui.py
ui:
	@python3 ui.py
