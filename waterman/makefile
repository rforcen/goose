lib: # generate .c file and compile it to generate .so
# goose --standalone -o test.c test.goose
	@goose -O2 --standalone --header pybind.h -o pybind.c pybind.goose
	@gcc -O3 -shared -fPIC -o libquickhull3d.so pybind.c get_addr.c
	@rm pybind.c pybind.h
	@python3 poly_ui.py
ui:
	@python3 poly_ui.py
