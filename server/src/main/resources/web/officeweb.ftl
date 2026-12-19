<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8" />
    <title>${file.name}预览</title>
    <link rel='stylesheet' href='xlsx/plugins/css/pluginsCss.css' />
    <link rel='stylesheet' href='xlsx/plugins/plugins.css' />
    <link rel='stylesheet' href='xlsx/css/luckysheet.css' />
    <link rel='stylesheet' href='xlsx/assets/iconfont/iconfont.css' />
    <script src="xlsx/plugins/js/plugin.js"></script>
    <script src="xlsx/luckysheet.umd.js"></script>
    <script src="js/watermark.js" type="text/javascript"></script>
    <script src="js/base64.min.js" type="text/javascript"></script>
</head>
<#if pdfUrl?contains("http://") || pdfUrl?contains("https://") || pdfUrl?contains("ftp://")>
    <#assign finalUrl="${pdfUrl}">
<#else>
    <#assign finalUrl="${baseUrl}${pdfUrl}">
</#if>
<script>
    /**
     * 初始化水印
     */
    function initWaterMark() {

        let watermarkTxt = '${watermarkTxt!''}';
        if (watermarkTxt !== '') {
            watermark.init({
                watermark_txt: '${watermarkTxt!''}',
                watermark_x: 0,
                watermark_y: 0,
                watermark_rows: 0,
                watermark_cols: 0,
                watermark_x_space: ${watermarkXSpace!'10'},
                watermark_y_space: ${watermarkYSpace!'10'},
                watermark_font: '${watermarkFont!'微软雅黑'}',
                watermark_fontsize: '${watermarkFontsize!'18px'}',
                watermark_color: '${watermarkColor!'black'}',
                watermark_alpha: ${watermarkAlpha!'0.2'},
                watermark_width: ${watermarkWidth!'240'},
                watermark_height: ${watermarkHeight!'80'},
                watermark_angle: ${watermarkAngle!'10'},
            });
        }
    }

</script>
<style>
    * {
        margin: 0;
        padding: 0;
    }

    html, body {
        height: 100%;
        width: 100%;
    }

</style>
<body>
<div id="lucky-mask-demo" style="position: absolute;z-index: 1000000;left: 0px;top: 0px;bottom: 0px;right: 0px; background: rgba(255, 255, 255, 0.8); text-align: center;font-size: 40px;align-items:center;justify-content: center;display: none;">加载中</div>
<p style="text-align:center;">
<div id="button-area">
    <label><button onclick="tiaozhuan()">跳转HTML预览</button></label>
    <button id="confirm-button" onclick="print()">打印</button>
</div>
<div id="luckysheet" style="margin:0px;padding:0px;position:absolute;width:100%;left: 0px;top: 20px;bottom: 0px;outline: none;"></div>

<script src="xlsx/luckyexcel.umd.js"></script>
<script>
    function tiaozhuan(){
        var test = window.location.href;
        test = test.replace(new RegExp("&officePreviewType=xlsx",("gm")),"");
        test = test+'&officePreviewType=html';
        window.location.href=test;
    }
    var url = '${finalUrl?js_string}';
    var baseUrl = '${baseUrl}'.endsWith('/') ? '${baseUrl}' : '${baseUrl}' + '/';
    if (!url.startsWith(baseUrl)) {
        url = baseUrl + 'getCorsFile?urlPath=' + encodeURIComponent(Base64.encode(url));
    }
    let mask = document.getElementById("lucky-mask-demo");
    function loadText() {
        initWaterMark(); // 是否显示水印
        var value = url;
        var name = '${file.name}';
        if(value==""){
            return;
        }
        // mask.style.display = "flex";
        transformWithWorker(value, name).then(function(exportJson){
            mask.style.display = "none";
            window.luckysheet.destroy();
            window.luckysheet.create({
                container: 'luckysheet', //luckysheet is the container id
                lang: "zh",
                showtoolbarConfig:{
                    image: true,
                    print: true, //关闭打印按钮  启用也不能用 等以后看情况而定
                    exportXlsx: true, //关闭导出按钮  启用也不能用  等以后看情况而定
                },
                allowCopy: true, // 是否允许拷贝
                showtoolbar: true, // 是否显示工具栏
                showinfobar: false, // 是否显示顶部信息栏
                // myFolderUrl: "/",//作用：左上角<返回按钮的链接
                showsheetbar: true, // 是否显示底部sheet页按钮
                showstatisticBar: true, // 是否显示底部计数栏
                sheetBottomConfig: true, // sheet页下方的添加行按钮和回到顶部按钮配置
                allowEdit: true, // 是否允许前台编辑
                enableAddRow: false, // 允许增加行
                enableAddCol: false, // 允许增加列
                userInfo: false, // 右上角的用户信息展示样式
                showRowBar: true, // 是否显示行号区域
                showColumnBar: false, // 是否显示列号区域
                sheetFormulaBar: false, // 是否显示公式栏
                enableAddBackTop: true,//返回头部按钮
                forceCalculation: false, //下面是导出插件 默认关闭
                data: exportJson.sheets,
                title: exportJson.info.name,
                userInfo: exportJson.info.name.creator,
            });
        }, function(error){
            console.error('加载Excel失败:', error);
            alert("读取excel文件内容失败!");
        });
    }
    // Web Worker 方式转换 Excel，避免大文件阻塞主线程；不支持 Worker 时回退主线程转换
    function transformWithWorker(value, name) {
        return new Promise((resolve, reject) => {
            if (!window.Worker) {
                transformOnMainThread(value, name, resolve, reject);
                return;
            }

            let worker;
            try {
                worker = new Worker('xlsx/luckyexcel-worker.js');
            } catch (error) {
                transformOnMainThread(value, name, resolve, reject);
                return;
            }

            let settled = false;
            const fallbackToMainThread = function(error) {
                if (settled) {
                    return;
                }
                settled = true;
                worker.terminate();
                if (error) {
                    console.warn('Excel Worker转换失败，回退主线程转换:', error);
                }
                transformOnMainThread(value, name, resolve, reject);
            };

            worker.onmessage = function(event) {
                const data = event.data || {};

                if (data.type === 'success') {
                    settled = true;
                    worker.terminate();
                    resolve(data.exportJson);
                    return;
                }

                if (data.type === 'error') {
                    fallbackToMainThread(data.message || 'Excel转换失败');
                }
            };

            worker.onerror = function(error) {
                fallbackToMainThread(error && error.message ? error.message : error);
            };

            worker.postMessage({
                url: value,
                name: name
            });
        });
    }

    function transformOnMainThread(value, name, resolve, reject) {
        try {
            LuckyExcel.transformExcelToLuckyByUrl(value, name, function(exportJson, luckysheetfile) {
                if (!exportJson || !exportJson.sheets || exportJson.sheets.length === 0) {
                    reject(new Error("读取excel文件内容失败!"));
                    return;
                }

                resolve(exportJson);
            }, function(error) {
                reject(error);
            });
        } catch (error) {
            reject(error);
        }
    }
    loadText();
    // 打印时，获取luckysheet指定区域html内容，拼接至div，隐藏luckysheet容器并显示打印区域html
    function to_print() {
        const html = luckysheet.getRangeHtml();
        document.querySelector('#print-html').innerHTML = html;
        document.querySelector('#print-area').style.display = 'block';
        document.querySelector('#button-area').style.display = 'none';
    }
</script>
</body>
</html>
