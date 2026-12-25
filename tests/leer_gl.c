// leer FORMATO_GL ANCHO ALTO DATOS SALIDA: que ve OpenGL (Mesa) en una textura comprimida
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned int u32; typedef int i32; typedef void *P;
static P egl; static P (*gpa)(const char *);
#define E(r, n, a) r(*n) a = dlsym(egl, #n)
#define G(r, n, a) r(*n) a = gpa(#n)
int main(int c, char **v) {
	u32 fmt = strtoul(v[1], 0, 0); int w = atoi(v[2]), h = atoi(v[3]);
	FILE *f = fopen(v[4], "rb"); fseek(f, 0, 2); long n = ftell(f); rewind(f); char *d = malloc(n); fread(d, 1, n, f); fclose(f);
	egl = dlopen("libEGL.so.1", RTLD_NOW); if (!egl) return puts(dlerror());
	gpa = dlsym(egl, "eglGetProcAddress");
	P (*getdpy)(u32, P, const i32 *) = gpa("eglGetPlatformDisplayEXT");
	E(int, eglInitialize, (P, i32 *, i32 *)); E(int, eglChooseConfig, (P, const i32 *, P *, i32, i32 *)); E(int, eglBindAPI, (u32)); E(P, eglCreateContext, (P, P, P, const i32 *)); E(int, eglMakeCurrent, (P, P, P, P)); E(i32, eglGetError, (void));
	P dpy = getdpy(0x31DD, 0, 0); i32 a, b; if (!eglInitialize(dpy, &a, &b)) return printf("egl %x\n", eglGetError());
	i32 at[] = {0x3040, 0x40, 0x3033, 0, 0x3038}; P cfg; i32 nc = 0; eglChooseConfig(dpy, at, &cfg, 1, &nc); eglBindAPI(0x30A0);
	i32 ca[] = {0x3098, 3, 0x3038}; P ctx = eglCreateContext(dpy, nc ? cfg : 0, 0, ca); if (!ctx) return printf("ctx %x\n", eglGetError());
	if (!eglMakeCurrent(dpy, 0, 0, ctx)) return printf("mc %x\n", eglGetError());
	G(const char *, glGetString, (u32)); G(void, glGenTextures, (i32, u32 *)); G(void, glBindTexture, (u32, u32)); G(void, glCompressedTexImage2D, (u32, i32, u32, i32, i32, i32, i32, P)); G(u32, glGetError, (void)); G(void, glTexParameteri, (u32, u32, i32));
	G(void, glGenFramebuffers, (i32, u32 *)); G(void, glBindFramebuffer, (u32, u32)); G(void, glFramebufferTexture2D, (u32, u32, u32, u32, i32)); G(void, glTexImage2D, (u32, i32, i32, i32, i32, i32, u32, u32, P)); G(void, glViewport, (i32, i32, i32, i32));
	G(u32, glCreateShader, (u32)); G(void, glShaderSource, (u32, i32, const char **, i32 *)); G(void, glCompileShader, (u32)); G(u32, glCreateProgram, (void)); G(void, glAttachShader, (u32, u32)); G(void, glLinkProgram, (u32)); G(void, glUseProgram, (u32)); G(void, glDrawArrays, (u32, i32, i32)); G(void, glReadPixels, (i32, i32, i32, i32, u32, u32, P)); G(void, glGenVertexArrays, (i32, u32 *)); G(void, glBindVertexArray, (u32)); G(void, glActiveTexture, (u32)); G(void, glGetShaderInfoLog, (u32, i32, i32 *, char *));
	printf("%s | %s\n", glGetString(0x1F01), glGetString(0x1F02));
	u32 t[2]; glGenTextures(2, t); glBindTexture(0xDE1, t[1]); glTexImage2D(0xDE1, 0, 0x8058, w, h, 0, 0x1908, 0x1401, 0); u32 fb; glGenFramebuffers(1, &fb); glBindFramebuffer(0x8D40, fb); glFramebufferTexture2D(0x8D40, 0x8CE0, 0xDE1, t[1], 0);
	glBindTexture(0xDE1, t[0]); glCompressedTexImage2D(0xDE1, 0, fmt, w, h, 0, n, d); u32 er = glGetError(); if (er) return printf("error %x\n", er);
	glTexParameteri(0xDE1, 0x2801, 0x2600); glTexParameteri(0xDE1, 0x2800, 0x2600);
	const char *vs = "#version 300 es\nvoid main(){vec2 p=vec2(gl_VertexID&1,gl_VertexID>>1)*4.-1.;gl_Position=vec4(p,0,1);}", *fs = "#version 300 es\nprecision highp float;uniform sampler2D t;out vec4 o;void main(){o=texelFetch(t,ivec2(gl_FragCoord.xy),0);}";
	u32 p = glCreateProgram(); for (int i = 0; i < 2; i++) { u32 s = glCreateShader(i ? 0x8B30 : 0x8B31); glShaderSource(s, 1, i ? &fs : &vs, 0); glCompileShader(s); char l[999] = ""; glGetShaderInfoLog(s, 999, 0, l); if (*l) puts(l); glAttachShader(p, s); }
	glLinkProgram(p); glUseProgram(p); u32 va; glGenVertexArrays(1, &va); glBindVertexArray(va); glViewport(0, 0, w, h); glDrawArrays(4, 0, 3);
	char *o = malloc(w * h * 4); glReadPixels(0, 0, w, h, 0x1908, 0x1401, o); er = glGetError(); if (er) return printf("error2 %x\n", er);
	f = fopen(v[5], "wb"); fwrite(o, 1, w * h * 4, f); fclose(f); return 0;
}
