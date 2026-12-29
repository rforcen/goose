tk: tk.goose callback.c
	@goose -O2 --standalone -o ui.c ui.goose
	@gcc -O3 -o ui ui.c callback.c -ltcl8.6 -lm
	@rm -fr ui.c
	@./ui