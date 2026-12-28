document.addEventListener('DOMContentLoaded', function () {
    var form = document.getElementById('delete-account-form');
    if (!form) return;
    form.addEventListener('submit', function (event) {
        if (!window.confirm('هل أنت متأكد من حذف حسابك وكافة بياناتك نهائياً؟ لا يمكن التراجع عن هذا الإجراء.')) {
            event.preventDefault();
        }
    });
});
