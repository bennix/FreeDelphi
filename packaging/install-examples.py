"""Install new example resources without overwriting a user's edited project."""
from pathlib import Path
import hashlib
import os
import shutil
import sys
import tempfile


# Unmodified files shipped with the first component kits can be upgraded in place.
PREVIOUS = {
    'examples/streaming-chat/streamchatlayout.pas': ['4ee3922df348b9603cdb3ef23e7adb4ac1cd51d9ad025ac46753d2d43a0f4236'],
    'examples/streaming-chat/streamchatlayout.lfm': ['4e7011f59772568d365e1390ceacbe9116c36e625282182bbf632d13f046d0ae'],
    'examples/kitten-vision/kittenvision.lpr': ['b925a786966ef74dc8e401fda27c697e64515ce9916aae7815732159d92a1f29'],
    'examples/kitten-art/kittenartlayout.pas': ['540ca20f5c577a3167c92c5d7124f802848e3beb3c19ceeb4809828a82649f5c'],
    'examples/kitten-art/kittenartlayout.lfm': ['6da323bbc7887277d4aa22a36d644842cd8c35b03e6cf9b27240db3148addac4'],
    'examples/image-models/imagemodelslayout.pas': ['d11da5b099e7225d8bf5f32021660ff11da9ab0ec3bad2777c2ed5869a2c87be'],
    'examples/image-models/imagemodelslayout.lfm': ['c644f0da451d19ad6c8276801ad9b11937edf23a8122c31e66fa1cf2fe363dbd'],
    'examples/blue-sky/bluesky.lpr': ['f6261291531ad4f66a48e3edce7c91b42e146eeb66597e0bdd7e7fa226b158a3'],
    'examples/ai-tool-system/toolsystemform.pas': ['331704c8b2fa393fbc0600aea4f40a51a17da57a44621002dbfca85292849477'],
    'examples/ai-tool-system/toolsystemform.lfm': ['e6e664b1c86137d0174b318cd30c579ce7804e9a452ccb57b399b932fce0dd08'],
    'examples/ai-tool-shared/toolwork.pas': ['0e8a20707b11deb78a33cd40b1838cae9e13914316fc4b94ed59477047fb64d5'],
    'examples/ai-tool-shared/README.md': ['65d477989e26942b4e3b407c4d3000742e21ddf0e526f5354369d61800998cd1'],
    'examples/ai-tool-pdf/toolpdfform.pas': ['2dfa21e67da477c34661372b0d7ccc011dccb9bb8cb4d71714f589b80bf84149'],
    'examples/ai-tool-pdf/toolpdfform.lfm': ['a4a4e835c70f436b27e9c3147898c53903e7017da93cbd7f79452bec1f244ec7'],
    'examples/ai-tool-data/tooldataform.pas': ['b65e67039220a03dacee93239fc0067b927d10f2b90dcac9bb1e05b59018e36b'],
    'examples/ai-tool-data/tooldataform.lfm': ['1c7e4a7f31c526ef999c2640ecbc4a144c60c6e434c50b3a223a00f2d24064e2'],
    'examples/ai-response/airesponselayout.pas': ['531a1f0ac139d3e43fd3e2fd2c415ccbc557ddfc315d817cf99425dad810ed31'],
    'examples/ai-response/airesponselayout.lfm': ['37b4951dc52980c72cf7ebdee2bcf73d7e612e7b53ba55ba62c8591e4660cf61'],
    'examples/ai-preview/aipreviewlayout.pas': ['9a800c24b30263969a3a29bdcbc63247925300651a4107cd16173b85894d3695'],
    'examples/ai-preview/aipreviewlayout.lfm': ['c16444c8672332f6ae6526be7682b0f0f0752a35d35e899531382b54465cb992'],
    'examples/ai-demo-shared/demochatlayout.pas': ['3db4325bf1cec837feb1d03f5dfeec18a2e99138f194fe15fcee9e99f04a94c4'],
    'examples/ai-demo-shared/demochatlayout.lfm': ['af4a4db3e5dbce520a8221d8bda13ef73b2ac1398012d8f10136b9975e51cf93'],
    'examples/README.md': ['775480ea05ee42ed9986748419a18306fa89257bc969637360a563967b5a3842'],
    'components/fdtools.pas': ['f4c0008d496580e2910f4b01111723e8e75b2aa621c666d9f6fc76ad8af5f59a'],
    'components/fdimagegen.pas': ['c803a7e72306c5eeec7803cd4bd271950f8f750d4793e13eb33f0ec7e966536d'],
    'components/fdaistream.pas': ['00f4851883498139ff5ac5b065fefb20f0e32e9b7c676f65113f521f9f15bc4a'],
    'examples/ai-demo-shared/demochat.pas': ['472682455b52a5b648757f45049d05f83d4858df4c80b6fdff3e287c6b49a854', 'dad790518c792657ea48b0172a33b4a198c05d18eb2bfa76adb222405b7713ee'],
    'examples/ai-preview/aipreview.lpr': ['6d3b8b963895108206a0660138477f984b42623c35418b8444fef9ba8ff5961d'],
    'examples/ai-response/airesponse.lpr': ['8f17afe6c0b584b9061e86fb4c4796437324019f0bc62a6c760f349e9bf82107', '186e2aaba358a4a65e9fb017c10c1ffe1494c492f738fd2d4b784dd743091a43', '644711e208a9cf8672a4c5a164aa6751f914764c3444935ca66ab2c6fedb3aea'],
    'examples/ai-tool-data/tooldata.lpi': ['da16874c5c2a7f96e1836d70bff24e77ca182786da7cadd28a0203eb251a27e8'],
    'examples/ai-tool-data/tooldata.lpr': ['b1dc8321c23a82981513d535da28c4e14661813ee64b550eed7ed291edc8effd'],
    'examples/ai-tool-pdf/toolpdf.lpi': ['5a8282ba3a624db1abd86a2bda94329e29c4edaf6e730ee3166305910d614f3f'],
    'examples/ai-tool-pdf/toolpdf.lpr': ['dc506a3e5b1483ab417047646f4f29cd52f5b1cf3b39879a69c3b2673f2ffac7'],
    'examples/ai-tool-shared/tooldemo.pas': ['5594fac1c6ca7920e9c68523a7222ef610ec163efc725f7ff02979f134f8dc41', '58565aad60f9e7a3e50953add845364b898a9ba2b63fed40bf4ff7851c897364'],
    'examples/ai-tool-system/toolsystem.lpi': ['9ef5886d41aa8c305a6ca072477c7cb200916229fd24a15c753e34957086352c'],
    'examples/ai-tool-system/toolsystem.lpr': ['771ae03e7ac916e7faa4777ee0b2cf35375bac435bfede8bb40ae1642f1d970f'],
    'examples/blue-sky/bluesky.lpi': ['40c19a4d383d526623d12df5e9093cbb062fe5e70e778a98b4d3a3b30ecc8332'],
    'examples/chart-export/exportchart.lpi': ['95844104e0d8b2568b3ff29a29e271d75efa5b30403aaa79ebdf0a6c8e0c3ec9'],
    'examples/chart-export/exportchart.lpr': ['ba6ede56f443cead1ade697087c09aaf2d1980bc996cb89ef8fb0d4107bbedbf'],
    'examples/column-picker/columnpicker.lpi': ['37889aedfb63be8749e806cdeaa2548c3d6f340d7036042a5aa73af5e2762538'],
    'examples/column-picker/columnpicker.lpr': ['309fd87a2d65cb7bc45e53eeaf9207fa1cd8569f4f24165bea184f2ef9494944'],
    'examples/custom-meter/custommeter.lpi': ['7ad6ccfc77163f1f73ad67663b6814c16b3d2de04f74e82331ccfcf82dd90df1'],
    'examples/dataset-library/datasets.lpi': ['0fe3998f4e74d3c4943f5b008d7a2d7f2e9d953dd10a8deaa4115a7352fc7b0c'],
    'examples/dataset-library/datasets.lpr': ['5ee1b4ebf613ca04e1baa493cf3aabc096e3e30830e4d6aa3fc143fa1b6c7167'],
    'examples/dialog-layout/dialoglayout.lpi': ['227f79fdbf993518586cc6ef95de94a4ebd2041d12fb56cb52a43b2a43438f5b'],
    'examples/dialog-layout/dialoglayout.lpr': ['d1daf46e59b3c5340be0ecf94f0552c8718b4c3297a228ca9a6b8bafa760f85e'],
    'examples/editor-dialogs/editordialogs.lpi': ['3e49ddbf3ff709d100aabbb17003dc82730a80b5b900801085a021d177909139'],
    'examples/editor-dialogs/editordialogs.lpr': ['a817a8f7504579990f2559330a0d2a65f312a92434d8365bb94aee509c49f1d4'],
    'examples/editor-tools/editortools.lpi': ['982a6bd40f12056ef263314ff80ace32493b0d45eee1ab0ebc2d6300485b97b0'],
    'examples/editor-tools/editortools.lpr': ['358e54be967c0c150249277d9c94252f932f5c8ce39b38d866dd5dc680b05311'],
    'examples/file-browser/filebrowser.lpi': ['2a3da155509abff247fd8b321eac4d5734cd887d2e16dec2b0487c273dd942ae'],
    'examples/file-browser/filebrowser.lpr': ['d7a932145bac195d5a2224604208fabe9da08de2fae7e7fffe09c440ee7946d1'],
    'examples/filter-browser/filterbrowser.lpi': ['025ffff23863f84feb74989971a1a89f574090bd461aa32189ef86a08d3680c7'],
    'examples/filter-browser/filterbrowser.lpr': ['ca753d6395c3fa633d7b557e5c708ce2b6cad0289aca02e3ae1084d9d9152f71'],
    'examples/help-browser/helpbrowser.lpi': ['94fa276d1b3fce88bd40a159ca2d5f39fc8c0c01b419a1a7978e402e490abd8f'],
    'examples/help-browser/helpbrowser.lpr': ['8b7500dd410d7ac7233043de169e62c3b586821fbc001a2f9c4acba12f988446'],
    'examples/image-models/imagemodels.lpr': ['88c0462d05b2b8ef9963c8a47982c0cb025a2923cdcf4bb1a03fd369260a2768', 'f9ba956c1aec3f843738e1b7764417ed7092c147c95e39d96c3d529c86914a78', 'fb73614bf22f1f7a591cb680a213aa80613e4f5f7e172a71bb9d9cf247153b0a'],
    'examples/inventory-fields/inventory.lpi': ['b217d2506e1ee9ea4bd6ef9847634d109bb66890526d20d3ca6b156bb77e6c67'],
    'examples/inventory-fields/inventory.lpr': ['e973959bf3bac5bae3b2ed4f792df46eaeb1276db17aabe0b9f9a487e94339c0'],
    'examples/kitten-art/kittenart.lpi': ['b238c922ed2fa0853e28fc655694b1065036b2a792534553e87fdfab5cd0143d'],
    'examples/kitten-art/kittenart.lpr': ['3e425f876e90b617acc702b951e8f367909173f3af51c2af989220b1ac5575f8', '10ed384554a2bf8088798063fb2c7171bd8b526f1bcb4cb78adc6bb7b9230b5f'],
    'examples/kitten-vision/kittenvision.lpi': ['e95df0e7d0a06f8ca8191b9575390d8f71e49ac2079c5bece9c150d5107f78dd'],
    'examples/language-editor/languageeditor.lpi': ['f79cb09e4f547b2e3e38f606c01745a5b7ab28ba48169bb5c450f1bb9e180825'],
    'examples/language-editor/languageeditor.lpr': ['3f20dd2d812a70018c0e107a6cb3b7dea0e2f981af79eaa16253397ad4926cda'],
    'examples/local-worker/localworker.lpi': ['99e2895aa2015567dd2a8e6ba26a1e1ec1bf02617fd745b22fe5b284929ea1ba'],
    'examples/local-worker/localworker.lpr': ['1085b7564f4c86c666f54f9c20a18c4755060ec0d0b1e2864f33c7c84e2da061', '7e3d535d66b8530b0e845f5ae460aa351a106a0a12afc89a09940a62d97721a7'],
    'examples/media-studio/mediastudio.lpr': ['d63b6b8397c0e4ade1f1b264b7f59382b165a273a48eb2c48a4b66302780cb6a'],
    'examples/pattern-studio/pattern.lpi': ['a21b3831b4d92fe13350aecdc75d2a829225651ffb2ad467e3fd73b1b2e56b2c'],
    'examples/pattern-studio/pattern.lpr': ['334a3e12f6cc8d57bd2cf5101abbba200a9d628c92ca031b673da941214ddc34'],
    'examples/queued-preview/queuedpreview.lpi': ['8863540b1c3a4a7495a2084da524177a6268bdff988f51b02a96b9152a0c69db'],
    'examples/queued-preview/queuedpreview.lpr': ['e6c2649db6c9ca539c088ae594b2176249ec58905b461956876689ac212599bd'],
    'examples/sqlite-library/librarydemo.lpi': ['30a1d318e4393357d732f22805f34eeb7a322caa99c15e01a97c408f78e26fb4'],
    'examples/standard-survey/survey.lpi': ['6a5be2a55ac64673cdfc9172d060cd8805c6cbe366ae4492872fad04b7af9cad'],
    'examples/standard-survey/survey.lpr': ['239780db2a0079d837099232173c002664bcf56be366781a2e7e2b9351087fc7'],
    'examples/streaming-chat/streamchat.lpr': ['dd1dc2120dfbaf09057b24c9b9d20b84693ec672340092f12624e0fb8667756d', '13f5c1fee23b8b8d02237b511e693988fd40cd65d37601694493d25c0fd79732'],
    'examples/tabbed-notes/tabnotes.lpi': ['eb77424c4ee591844a3e61acee33b9ede44a6231c2191571e075d220575c6a2d'],
    'examples/tabbed-notes/tabnotes.lpr': ['c72c0b58fe9431445c6c5cfb27cb9f2034d1cfc790f31debb43c5a88b2089047'],
    'components/freedelphicontrols.pas': ['d48f625a61d60516646871ba6db9d06c918a8a20c5113652796cc5d39fd91155'],
    'components/icons/build.py': ['2db73c3f9f2b556c4029eb9b5e505a137712da98c1aac61a55ead07131efab3d'],
    'components/fdpalette.res': ['fd0a9dac9ffd0f2d12103b45eeea7cffa9cd3e996741af090de13780a27cef56'],
    'components/fdai.pas': ['752c6cf87e168d4214cbc91986dc4802e8c41eeb646ae169c3a9d7f817c9192d', '151e39264b32092f83ccdf68c20026e3e3082d7454d0565f5f25dd255da5e3a5'],
    'examples/streaming-chat/streamchat.lpi': ['bfd645c142f64237deb8685c486b44e4b92b2a8289f390b618d9eaeb7ee98a6c', '500763d1ac29ad09fcaaddcc45528c5165beb04e9e0e2ee91d4bb9524d15dcb4'],
    'examples/media-studio/mediastudio.lpi': ['0aaf4e9fafdcb18d5c1ad4a4e8c69a9a9e80cdc63a8c6c00437c2ed67979f649', '01647c962f42f8f698b038b1d60612c68fafe1f8baa1f330e7ba73330f323ae2'],
    'examples/image-models/imagemodels.lpi': ['03e1a2792fd428443755eae641e5674829d1c6989bbd2d1a8a55e3f0816960a5', '762c1d0408deb05b33b0f2e2fdd48fde1723218a8955d32dfd585f22ff55eed2'],
    'examples/ai-response/airesponse.lpi': ['bb54baf82fb4540df2e29b3b54191d1c4896d22f5816d51399d74ef9d80352f8', '8215649ca8517ef6c97198a5bc85fc57fbebbe8b9ff789eff1c7c5175e9e048a'],
    'examples/ai-preview/aipreview.lpi': ['bafe9fd270cfb9c79b885e1bf03550c16d3d4d64ff40715020e8184f3d2ce948', 'e3e419d2c64ec86e42ba5e2ce9c87b96e81d416fa8354d46701f20be6472b3f9'],
    'components/freedelphicontrols.lpk': ['1968f2fb1c949e6f0da19052e9068194bcf0c6fdabcd027891aa8226256c6df0', '2114e9991be58b91caff8db65aea9c933ad80ba373d1fa86f616966282ca94c2'],
    'README.md': ['a3a7172add04478f7ad488fc320f5e5dae3d59416cb34856ebb8a88544881272'],
    'examples/sqlite-library/librarydemo.lpr': ['ff1e42fe0760a22ebf215371ea66daacb01d81eaef37ee8f80b368954adcac1d', '4c4e0622ebb39bc2e5702fbb8657c2d6d3cba81593a7622136f64e69dc6ee896', '4636f974bb1b70ceecbfc1cd583300bf6cbc54c5a7b6b7afbb4e4db79adceaac'],
    'components/fdregister.pas': ['c8d414457d23fda4d613598b19fdc169b2d77fb547245721a701b27dfabbc2cd', '28acf9bc7d975346ee102a2549491c87a759c1b38b9d63afd411171246643abd', 'c8d414457d23fda4d613598b19fdc169b2d77fb547245721a701b27dfabbc2cd'],
    'examples/custom-meter/custommeter.lpr': ['5d114dbffe2e0c8749da4abe5ed0833617ba816b5026f00fb26170385f7fcf14'],
}


def install(source, destination):
    for item in source.rglob("*"):
        if not item.is_file():
            continue
        target = destination / item.relative_to(source)
        previous = PREVIOUS.get(item.relative_to(source).as_posix(), ())
        replace = target.is_file() and previous and hashlib.sha256(target.read_bytes()).hexdigest() in previous
        if target.exists() and (not replace or target.read_bytes() == item.read_bytes()):
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(dir=target.parent) as partial:
            with item.open("rb") as data:
                shutil.copyfileobj(data, partial)
            partial.flush()
            os.chmod(partial.name, 0o644)
            if replace:
                # Preserve the temporary file for its context manager to clean up.
                with tempfile.TemporaryDirectory(dir=target.parent) as stage:
                    update = Path(stage) / target.name
                    os.link(partial.name, update)
                    os.replace(update, target)
                continue
            try:
                os.link(partial.name, target)
            except FileExistsError:
                pass


if __name__ == "__main__":
    install(Path(sys.argv[1]), Path(sys.argv[2]))
