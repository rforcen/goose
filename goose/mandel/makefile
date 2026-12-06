test: test.goose mandel.goose
	@goose build test.goose
	@./test
	@display mandelMT.pam
	@display mandelSIMD.pam

lib:
	@cc -fpic -shared gmp_pool.c -o libgmp_pool.so -lgmp

debug:
	@goose --standalone -o sd.c sd.goose
	@clang -g -fverbose-asm -O3 -march=native -mavx2 -mavx512f -S sd.c

mp:
	@goose build mandelMP.goose
	@./mandelMP
	@display mandelMP.pam

sd:
	@goose build sd.goose
	@./sd

clean:
	@rm -f *.pam *.c test *.s
