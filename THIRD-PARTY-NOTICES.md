# Third-party notices

OtoDrop's own code is under the [MIT License](https://github.com/mcc311/otodrop/blob/main/LICENSE). The app also includes the software below, each under its own license. The full license texts are in `OtoDrop.app/Contents/Resources/licenses`, and in [`tools/licenses`](https://github.com/mcc311/otodrop/tree/main/tools/licenses) in the source code.

Versions are those in OtoDrop 1.3.3.

| Software | Version | License | License text |
| --- | --- | --- | --- |
| [FFmpeg](https://ffmpeg.org) (`ffmpeg`, `ffprobe`) | 9.1 | LGPL 2.1 or later | `FFmpeg-LGPL-2.1.txt` |
| [LAME](https://lame.sourceforge.io), inside FFmpeg | 4.1 | LGPL 2 or later | `LAME-LGPL-2.0.txt` |
| [Python](https://www.python.org) | 3.13.18 | PSF License 2 | `Python.txt` |
| OpenSSL, Expat, libffi, libmpdec and other parts of Python | OpenSSL 3.5.10 | Various | `Python-components.txt` |
| [bzip2](https://sourceware.org/bzip2/) and [liblzma](https://tukaani.org/xz/), inside Python | bzip2 1.0.8 | bzip2 license; 0BSD | [Below](#bzip2) |
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) and [yt-dlp-ejs](https://github.com/yt-dlp/ejs) | 2026.12.12; 0.9.0 | Unlicense | `yt-dlp.txt` |
| [Meriyah](https://github.com/meriyah/meriyah), inside yt-dlp-ejs | 7.4.2 | ISC | [Below](#meriyah) |
| [Astring](https://github.com/davidbonnet/astring), inside yt-dlp-ejs | 1.9.0 | MIT | [Below](#astring) |

OtoDrop may later download newer yt-dlp releases directly from the yt-dlp project. Their notices are in [yt-dlp's own list](https://github.com/yt-dlp/yt-dlp/blob/master/THIRD_PARTY_LICENSES.txt).

## FFmpeg and LAME

OtoDrop uses FFmpeg and LAME. FFmpeg is copyright © the FFmpeg developers. LAME is copyright © its authors. Both are covered by the GNU Lesser General Public License. OtoDrop doesn't own either project.

**Source code.** The exact, unmodified source archives, `ffmpeg-9.1.tar.xz` and `lame-4.1.tar.gz`, are attached to [each OtoDrop release](https://github.com/mcc311/otodrop/releases), next to the app. [`ffmpeg/build.sh`](https://github.com/mcc311/otodrop/blob/main/ffmpeg/build.sh) contains the full build configuration. It doesn't use FFmpeg's `--enable-gpl` or `--enable-nonfree` options.

**Using your own version.** `ffmpeg` and `ffprobe` are separate programs in `OtoDrop.app/Contents/Resources/tools`. You may change, rebuild and replace them, and reverse engineer them to debug your changes. After replacing them, sign both files and then `OtoDrop.app` again, each with `codesign --force --sign -`. A copy signed this way can't update itself.

**JPEG code in FFmpeg.** This software is based in part on the work of the Independent JPEG Group. FFmpeg's `libavcodec/jfdctfst.c`, `jfdctint_template.c` and `jrevdct.c` come from the Group's libjpeg and were changed by the FFmpeg developers; OtoDrop makes no further changes. Their history is in [FFmpeg's source repository](https://git.ffmpeg.org/ffmpeg.git).

## Python

OtoDrop includes a reduced copy of Python, from the builds published by [python-build-standalone](https://github.com/astral-sh/python-build-standalone). Changes: the Apple silicon and Intel builds are combined, unused modules (such as tkinter, sqlite3, curses, tests and pip) are removed, and the standard library is precompiled into a zip file. OtoDrop doesn't change Python's source code; python-build-standalone applies its own patches. See [`tools/build.sh`](https://github.com/mcc311/otodrop/blob/main/tools/build.sh).

## bzip2

```
This program, "bzip2", the associated library "libbzip2", and all
documentation, are copyright (C) 1996-2019 Julian R Seward.  All
rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions
are met:

1. Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

2. The origin of this software must not be misrepresented; you must
   not claim that you wrote the original software.  If you use this
   software in a product, an acknowledgment in the product
   documentation would be appreciated but is not required.

3. Altered source versions must be plainly marked as such, and must
   not be misrepresented as being the original software.

4. The name of the author may not be used to endorse or promote
   products derived from this software without specific prior written
   permission.

THIS SOFTWARE IS PROVIDED BY THE AUTHOR ``AS IS'' AND ANY EXPRESS
OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
ARE DISCLAIMED.  IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE
GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

Julian Seward, jseward@acm.org
bzip2/libbzip2 version 1.0.8 of 13 July 2019
```

## Meriyah

```
ISC License

Copyright (c) 2019 and later, KFlash and others.

Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted, provided that the above copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.
```

## Astring

```
Copyright (c) 2015, David Bonnet <david@bonnet.cc>

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```
